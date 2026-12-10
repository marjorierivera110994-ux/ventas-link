-- Caja: movimientos de dinero (compras, gastos, otros) y cierre diario.
-- Regla de negocio: una venta cuenta como COBRADA desde que el pedido está 'pagado' (pagado_at).
-- Las ventas pendientes o a crédito NO cuentan como dinero recibido.
-- Cada movimiento va con su tienda (tienda_id) y la base lo protege con RLS: cada dueña solo ve lo suyo.

create table public.caja_movimientos (
  id          uuid primary key default gen_random_uuid(),
  tienda_id   uuid not null references public.tiendas(id) on delete cascade,
  fecha       date not null default ((now() at time zone 'America/Guayaquil')::date),
  tipo        text not null check (tipo in ('ingreso','egreso')),
  categoria   text not null check (categoria in ('compra','gasto','otro_ingreso','otro_egreso','capital')),
  medio       text not null default 'efectivo' check (medio in ('efectivo','transferencia','tarjeta','otro')),
  monto       numeric(12,2) not null check (monto > 0 and monto < 10000000),
  concepto    text not null default '' check (char_length(concepto) <= 120),
  created_at  timestamptz not null default now(),
  constraint caja_tipo_categoria check (
    (categoria in ('compra','gasto','otro_egreso') and tipo = 'egreso') or
    (categoria in ('otro_ingreso','capital') and tipo = 'ingreso'))
);
create index caja_mov_tienda_fecha_idx on public.caja_movimientos (tienda_id, fecha);

create table public.caja_cierres (
  id               uuid primary key default gen_random_uuid(),
  tienda_id        uuid not null references public.tiendas(id) on delete cascade,
  fecha            date not null,
  capital_inicial  numeric(12,2) not null default 0 check (capital_inicial >= 0),
  ventas_cobradas  numeric(12,2) not null default 0,
  compras_pagadas  numeric(12,2) not null default 0,
  gastos_pagados   numeric(12,2) not null default 0,
  otros_ingresos   numeric(12,2) not null default 0,
  otros_egresos    numeric(12,2) not null default 0,
  saldo_final      numeric(12,2) not null,
  observaciones    text not null default '' check (char_length(observaciones) <= 500),
  created_at       timestamptz not null default now(),
  unique (tienda_id, fecha)
);

alter table public.caja_movimientos enable row level security;
alter table public.caja_cierres enable row level security;

create policy caja_mov_ver    on public.caja_movimientos for select to authenticated
  using (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())));
create policy caja_mov_crear  on public.caja_movimientos for insert to authenticated
  with check (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())));
create policy cierres_ver     on public.caja_cierres for select to authenticated
  using (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())));

-- Cálculo del día. Es la fórmula del cierre:
-- capital inicial + ventas cobradas + otros ingresos - compras pagadas - gastos pagados - otros egresos = saldo final
create or replace function public.calcular_caja(p_fecha date, p_capital numeric default 0)
returns jsonb language plpgsql stable security invoker set search_path = public as $$
declare
  v_t uuid; v_ventas numeric; v_compras numeric; v_gastos numeric; v_oi numeric; v_oe numeric; v_cap numeric;
begin
  select t.id into v_t from public.tiendas t where t.owner_id = (select auth.uid());
  if v_t is null then raise exception 'SIN_TIENDA' using errcode = 'P0001'; end if;
  if p_fecha is null then raise exception 'FECHA_INVALIDA' using errcode = 'P0001'; end if;
  v_cap := greatest(coalesce(p_capital, 0), 0);

  select coalesce(sum(p.subtotal), 0) into v_ventas from public.pedidos p
   where p.tienda_id = v_t and p.estado in ('pagado','entregado') and p.pagado_at is not null
     and (p.pagado_at at time zone 'America/Guayaquil')::date = p_fecha;
  select coalesce(sum(m.monto) filter (where m.categoria = 'compra'), 0),
         coalesce(sum(m.monto) filter (where m.categoria = 'gasto'), 0),
         coalesce(sum(m.monto) filter (where m.categoria = 'otro_ingreso'), 0),
         coalesce(sum(m.monto) filter (where m.categoria = 'otro_egreso'), 0)
    into v_compras, v_gastos, v_oi, v_oe
    from public.caja_movimientos m where m.tienda_id = v_t and m.fecha = p_fecha;

  return jsonb_build_object(
    'fecha', p_fecha,
    'capital_inicial', v_cap,
    'ventas_cobradas', v_ventas,
    'compras_pagadas', v_compras,
    'gastos_pagados', v_gastos,
    'otros_ingresos', v_oi,
    'otros_egresos', v_oe,
    'saldo_final', v_cap + v_ventas + v_oi - v_compras - v_gastos - v_oe);
end $$;

-- Guarda el cierre del día con los números del momento. Un cierre por día; no se edita (si hay error, se hace un ajuste).
create or replace function public.guardar_cierre_caja(p_fecha date, p_capital numeric default 0, p_observaciones text default '')
returns jsonb language plpgsql security invoker set search_path = public as $$
declare v_t uuid; v_c jsonb; v_id uuid;
begin
  select t.id into v_t from public.tiendas t where t.owner_id = (select auth.uid());
  if v_t is null then raise exception 'SIN_TIENDA' using errcode = 'P0001'; end if;
  v_c := public.calcular_caja(p_fecha, p_capital);
  begin
    insert into public.caja_cierres (tienda_id, fecha, capital_inicial, ventas_cobradas, compras_pagadas, gastos_pagados, otros_ingresos, otros_egresos, saldo_final, observaciones)
    values (v_t, p_fecha, (v_c->>'capital_inicial')::numeric, (v_c->>'ventas_cobradas')::numeric, (v_c->>'compras_pagadas')::numeric,
            (v_c->>'gastos_pagados')::numeric, (v_c->>'otros_ingresos')::numeric, (v_c->>'otros_egresos')::numeric,
            (v_c->>'saldo_final')::numeric, left(coalesce(p_observaciones, ''), 500))
    returning id into v_id;
  exception when unique_violation then
    raise exception 'CIERRE_EXISTE' using errcode = 'P0001';
  end;
  return v_c || jsonb_build_object('id', v_id);
end $$;

revoke execute on function public.calcular_caja(date, numeric) from public, anon;
revoke execute on function public.guardar_cierre_caja(date, numeric, text) from public, anon;
grant  execute on function public.calcular_caja(date, numeric) to authenticated, service_role;
grant  execute on function public.guardar_cierre_caja(date, numeric, text) to authenticated, service_role;
