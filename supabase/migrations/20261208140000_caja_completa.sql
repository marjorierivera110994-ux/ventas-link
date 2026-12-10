-- Caja completa: medio de pago por venta, ajustes autorizados con historial,
-- y ventas por medio de pago dentro del cálculo del día.
-- Reglas:
--  · Cada venta pagada guarda su medio de cobro (efectivo, transferencia, tarjeta u otro).
--    Si el vendedor no lo indica, se usa el que pidió el cliente al hacer el pedido.
--  · Los ajustes autorizados son correcciones de caja con motivo y nombre de quien autorizó.
--    Son solo para agregar: no se editan ni se borran (historial).
--  · El saldo final incluye los ajustes.

-- 1) Medio de cobro en cada pedido
alter table public.pedidos add column if not exists medio_cobro text
  check (medio_cobro in ('efectivo','transferencia','tarjeta','otro'));

-- 2) Al marcar como pagado se guarda el medio (p_medio es opcional)
drop function if exists public.actualizar_estado_pedido(uuid, text);

create or replace function public.actualizar_estado_pedido(p_pedido uuid, p_estado text, p_medio text default null)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_uid uuid := (select auth.uid()); v_p public.pedidos; v_agotados jsonb := '[]'::jsonb; v_medio text;
begin
  if v_uid is null then raise exception 'NO_AUTENTICADO' using errcode = 'P0001'; end if;
  select p.* into v_p from public.pedidos p join public.tiendas t on t.id = p.tienda_id
   where p.id = p_pedido and t.owner_id = v_uid for update of p;
  if not found then raise exception 'PEDIDO_NO_ENCONTRADO' using errcode = 'P0001'; end if;
  if p_estado is null or not ((v_p.estado = 'solicitado' and p_estado in ('confirmado','cancelado'))
       or (v_p.estado = 'confirmado' and p_estado in ('pagado','cancelado'))
       or (v_p.estado = 'pagado' and p_estado in ('entregado','cancelado'))) then
    raise exception 'CAMBIO_NO_PERMITIDO' using errcode = 'P0001', detail = v_p.estado || ' -> ' || coalesce(p_estado, '');
  end if;
  if p_medio is not null and p_medio not in ('efectivo','transferencia','tarjeta','otro') then
    raise exception 'MEDIO_INVALIDO' using errcode = 'P0001';
  end if;
  v_medio := case when p_estado = 'pagado' then coalesce(p_medio,
               case v_p.pago_preferido when 'transferencia' then 'transferencia'
                                       when 'efectivo' then 'efectivo'
                                       when 'tarjeta' then 'tarjeta'
                                       else 'otro' end) end;
  update public.pedidos p set estado = p_estado,
    confirmado_at = case when p_estado = 'confirmado' then now() else p.confirmado_at end,
    pagado_at     = case when p_estado = 'pagado'     then now() else p.pagado_at end,
    entregado_at  = case when p_estado = 'entregado'  then now() else p.entregado_at end,
    cancelado_at  = case when p_estado = 'cancelado'  then now() else p.cancelado_at end,
    medio_cobro   = case when p_estado = 'pagado'     then v_medio else p.medio_cobro end
  where p.id = v_p.id returning p.* into v_p;
  if p_estado = 'entregado' then
    with baja as (
      update public.productos pr set stock = greatest(pr.stock - i.q, 0)
      from (select it.producto_id, sum(it.cantidad)::integer as q from public.pedido_items it
            where it.pedido_id = v_p.id and it.producto_id is not null group by 1) i
      where pr.id = i.producto_id and pr.stock is not null
      returning pr.id, pr.nombre, pr.stock)
    select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'nombre', b.nombre)) filter (where b.stock = 0), '[]'::jsonb) into v_agotados from baja b;
  end if;
  return jsonb_build_object('id', v_p.id, 'numero', v_p.numero, 'estado', v_p.estado, 'agotados', v_agotados);
end $$;

revoke execute on function public.actualizar_estado_pedido(uuid, text, text) from public, anon;
grant  execute on function public.actualizar_estado_pedido(uuid, text, text) to authenticated, service_role;

-- 3) Ajustes autorizados con historial (solo se agregan)
create table if not exists public.caja_ajustes (
  id              uuid primary key default gen_random_uuid(),
  tienda_id       uuid not null references public.tiendas(id) on delete cascade,
  fecha           date not null default ((now() at time zone 'America/Guayaquil')::date),
  tipo            text not null check (tipo in ('suma','resta')),
  monto           numeric(12,2) not null check (monto > 0 and monto < 10000000),
  motivo          text not null check (char_length(motivo) between 3 and 200),
  autorizado_por  text not null check (char_length(autorizado_por) between 2 and 80),
  created_at      timestamptz not null default now(),
  created_by      uuid not null default auth.uid()
);
create index if not exists caja_ajustes_tienda_fecha_idx on public.caja_ajustes (tienda_id, fecha);

alter table public.caja_ajustes enable row level security;

drop policy if exists caja_ajustes_ver on public.caja_ajustes;
create policy caja_ajustes_ver on public.caja_ajustes for select to authenticated
  using (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())));

drop policy if exists caja_ajustes_crear on public.caja_ajustes;
create policy caja_ajustes_crear on public.caja_ajustes for insert to authenticated
  with check (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid()))
              and created_by = (select auth.uid()));

-- Historial: nadie puede cambiar ni borrar un ajuste
revoke update, delete on public.caja_ajustes from public, anon, authenticated;

-- 4) Cálculo del día: ventas por medio de pago + ajustes
create or replace function public.calcular_caja(p_fecha date, p_capital numeric default 0)
returns jsonb language plpgsql stable security invoker set search_path = public as $$
declare
  v_t uuid; v_ventas numeric; v_compras numeric; v_gastos numeric; v_oi numeric; v_oe numeric; v_cap numeric;
  v_ef numeric; v_tr numeric; v_tj numeric; v_ot numeric; v_as numeric; v_ar numeric;
begin
  select t.id into v_t from public.tiendas t where t.owner_id = (select auth.uid());
  if v_t is null then raise exception 'SIN_TIENDA' using errcode = 'P0001'; end if;
  if p_fecha is null then raise exception 'FECHA_INVALIDA' using errcode = 'P0001'; end if;
  v_cap := greatest(coalesce(p_capital, 0), 0);

  select
    coalesce(sum(p.subtotal) filter (where p.medio_cobro = 'efectivo'), 0),
    coalesce(sum(p.subtotal) filter (where p.medio_cobro = 'transferencia'), 0),
    coalesce(sum(p.subtotal) filter (where p.medio_cobro = 'tarjeta'), 0),
    coalesce(sum(p.subtotal) filter (where p.medio_cobro is null or p.medio_cobro = 'otro'), 0)
    into v_ef, v_tr, v_tj, v_ot
    from public.pedidos p
   where p.tienda_id = v_t and p.estado in ('pagado','entregado') and p.pagado_at is not null
     and (p.pagado_at at time zone 'America/Guayaquil')::date = p_fecha;
  v_ventas := v_ef + v_tr + v_tj + v_ot;

  select coalesce(sum(m.monto) filter (where m.categoria = 'compra'), 0),
         coalesce(sum(m.monto) filter (where m.categoria = 'gasto'), 0),
         coalesce(sum(m.monto) filter (where m.categoria = 'otro_ingreso'), 0),
         coalesce(sum(m.monto) filter (where m.categoria = 'otro_egreso'), 0)
    into v_compras, v_gastos, v_oi, v_oe
    from public.caja_movimientos m where m.tienda_id = v_t and m.fecha = p_fecha;

  select coalesce(sum(a.monto) filter (where a.tipo = 'suma'), 0),
         coalesce(sum(a.monto) filter (where a.tipo = 'resta'), 0)
    into v_as, v_ar
    from public.caja_ajustes a where a.tienda_id = v_t and a.fecha = p_fecha;

  return jsonb_build_object(
    'fecha', p_fecha,
    'capital_inicial', v_cap,
    'ventas_cobradas', v_ventas,
    'ventas_por_medio', jsonb_build_object('efectivo', v_ef, 'transferencia', v_tr, 'tarjeta', v_tj, 'otro', v_ot),
    'compras_pagadas', v_compras,
    'gastos_pagados', v_gastos,
    'otros_ingresos', v_oi,
    'otros_egresos', v_oe,
    'ajustes_suma', v_as,
    'ajustes_resta', v_ar,
    'saldo_final', v_cap + v_ventas + v_oi + v_as - v_compras - v_gastos - v_oe - v_ar);
end $$;

revoke execute on function public.calcular_caja(date, numeric) from public, anon;
grant  execute on function public.calcular_caja(date, numeric) to authenticated, service_role;
