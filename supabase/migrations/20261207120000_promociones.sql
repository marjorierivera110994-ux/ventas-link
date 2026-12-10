-- Promociones y descuentos (sección 19).
-- Tipos:
--   porcentaje   -> valor = % de descuento sobre el precio vigente
--   monto_fijo   -> valor = dólares de descuento por unidad
--   precio_fijo  -> valor = precio final por unidad
-- Reglas: producto (o todos), cantidad mínima por línea, fechas, y cupón opcional.
-- El servidor escoge, por cada línea del pedido, la promoción que deje el precio más bajo.
-- Precio normal y precio con promoción quedan guardados en cada línea del pedido.

create table if not exists public.promociones (
  id uuid primary key default gen_random_uuid(),
  tienda_id uuid not null references public.tiendas(id) on delete cascade,
  nombre text not null check (char_length(btrim(nombre)) between 1 and 80),
  tipo text not null check (tipo in ('porcentaje', 'monto_fijo', 'precio_fijo')),
  valor numeric(12,2) not null check (valor > 0 and valor < 10000000),
  producto_id uuid references public.productos(id) on delete cascade,
  cantidad_minima integer not null default 1 check (cantidad_minima between 1 and 20),
  cupon text check (cupon is null or char_length(cupon) between 3 and 20),
  inicio timestamptz not null default now(),
  fin timestamptz,
  activa boolean not null default true,
  created_at timestamptz not null default now(),
  constraint promociones_porcentaje_check check (tipo <> 'porcentaje' or (valor >= 1 and valor <= 100)),
  constraint promociones_fechas_check check (fin is null or fin > inicio)
);

create unique index if not exists promociones_cupon_unico
  on public.promociones (tienda_id, cupon) where cupon is not null;
create index if not exists promociones_tienda_idx on public.promociones (tienda_id, activa);

alter table public.promociones enable row level security;

drop policy if exists promociones_duena_todo on public.promociones;
create policy promociones_duena_todo on public.promociones
  for all to authenticated
  using (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())))
  with check (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())));

revoke all on public.promociones from anon;

alter table public.pedido_items add column if not exists precio_normal numeric(12,2);
alter table public.pedido_items add column if not exists promocion text;

-- Mejor promoción para una línea. Devuelve el precio final por unidad y el nombre de la promoción (o null).
create or replace function private.mejor_promo(
  p_tienda uuid, p_producto uuid, p_cantidad integer, p_precio numeric, p_cupon text
)
returns table (precio numeric, nombre text)
language sql
stable
set search_path = ''
as $$
  with cand as (
    select
      case pm.tipo
        when 'porcentaje' then round(p_precio * (100 - pm.valor) / 100.0, 2)
        when 'monto_fijo' then greatest(0, p_precio - pm.valor)
        when 'precio_fijo' then least(p_precio, pm.valor)
      end as nuevo,
      pm.nombre as nom
    from public.promociones pm
    where pm.tienda_id = p_tienda
      and pm.activa
      and now() >= pm.inicio
      and (pm.fin is null or now() < pm.fin)
      and (pm.producto_id is null or pm.producto_id = p_producto)
      and p_cantidad >= pm.cantidad_minima
      and (pm.cupon is null or pm.cupon = p_cupon)
  )
  select c.nuevo, c.nom from cand c
  where c.nuevo < p_precio
  order by c.nuevo asc
  limit 1;
$$;

-- Lista pública de promociones activas (sin revelar los códigos de cupón).
create or replace function public.promociones_publicas(p_slug text)
returns table (nombre text, tipo text, valor numeric, producto_id uuid, cantidad_minima integer, requiere_cupon boolean, fin timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select pm.nombre, pm.tipo, pm.valor, pm.producto_id, pm.cantidad_minima, (pm.cupon is not null), pm.fin
  from public.promociones pm
  join public.tiendas t on t.id = pm.tienda_id
  where t.slug = lower(btrim(coalesce(p_slug, ''))) and t.publicada
    and pm.activa and now() >= pm.inicio and (pm.fin is null or now() < pm.fin)
  order by pm.created_at;
$$;

-- crear_pedido ahora acepta un cupón opcional al final (las llamadas actuales siguen funcionando).
drop function if exists public.crear_pedido(text, uuid, jsonb, text, text, text, text, text, text, text);

create or replace function public.crear_pedido(p_slug text, p_clave uuid, p_items jsonb, p_nombre text, p_entrega text, p_pago text,
  p_direccion text default ''::text, p_tel text default null::text, p_nota text default ''::text, p_idioma text default 'es'::text,
  p_cupon text default null::text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_t public.tiendas; v_prev public.pedidos;
  v_id uuid := gen_random_uuid(); v_num integer; v_sub numeric(12,2) := 0; v_n integer;
  v_nombre text := btrim(coalesce(p_nombre, ''));
  v_tel text := nullif(regexp_replace(coalesce(p_tel, ''), '\D', '', 'g'), '');
  v_dir text := btrim(coalesce(p_direccion, ''));
  v_nota text := btrim(coalesce(p_nota, ''));
  v_idioma text := case when p_idioma in ('es','en','pt') then p_idioma else 'es' end;
  v_cupon text := nullif(upper(btrim(coalesce(p_cupon, ''))), '');
  v_lineas jsonb := '[]'::jsonb; v_precio numeric(12,2); v_var text; v_pprom numeric; v_pnom text; r record;
begin
  if p_clave is null then raise exception 'PEDIDO_INVALIDO' using errcode = 'P0001'; end if;
  if char_length(v_nombre) not between 1 and 80 then raise exception 'NOMBRE_INVALIDO' using errcode = 'P0001'; end if;
  if p_entrega is null or p_entrega not in ('retiro','domicilio') then raise exception 'ENTREGA_INVALIDA' using errcode = 'P0001'; end if;
  if char_length(v_dir) > 200 or (p_entrega = 'domicilio' and char_length(v_dir) < 5) then raise exception 'DIRECCION_INVALIDA' using errcode = 'P0001'; end if;
  if p_pago is null or p_pago not in ('transferencia','efectivo','tarjeta','billetera') then raise exception 'PAGO_INVALIDO' using errcode = 'P0001'; end if;
  if v_tel is not null and v_tel !~ '^[0-9]{7,15}$' then raise exception 'TELEFONO_INVALIDO' using errcode = 'P0001'; end if;
  if char_length(v_nota) > 300 then raise exception 'NOTA_INVALIDA' using errcode = 'P0001'; end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) not between 1 and 50 or octet_length(p_items::text) > 8000 then
    raise exception 'CARRITO_INVALIDO' using errcode = 'P0001';
  end if;

  select t.* into v_t from public.tiendas t where t.slug = lower(btrim(coalesce(p_slug, ''))) and t.publicada;
  if not found then raise exception 'TIENDA_NO_ENCONTRADA' using errcode = 'P0001'; end if;

  -- Mismo pedido enviado dos veces: se devuelve el que ya existe, sin crear otro.
  select p.* into v_prev from public.pedidos p where p.clave_cliente = p_clave;
  if found then
    if v_prev.tienda_id <> v_t.id then raise exception 'PEDIDO_INVALIDO' using errcode = 'P0001'; end if;
    return jsonb_build_object('id', v_prev.id, 'numero', v_prev.numero, 'subtotal', v_prev.subtotal, 'moneda', v_prev.moneda, 'repetido', true);
  end if;

  -- Cupón: si se escribió uno, debe existir y estar vigente.
  if v_cupon is not null and not exists (
    select 1 from public.promociones pm where pm.tienda_id = v_t.id and pm.cupon = v_cupon and pm.activa
      and now() >= pm.inicio and (pm.fin is null or now() < pm.fin)) then
    raise exception 'CUPON_INVALIDO' using errcode = 'P0001';
  end if;

  -- Freno de abuso: nadie puede inundar una tienda con pedidos falsos.
  select count(*) into v_n from public.pedidos p where p.tienda_id = v_t.id and p.created_at > now() - interval '10 minutes';
  if v_n >= 30 then raise exception 'DEMASIADOS_PEDIDOS' using errcode = 'P0001'; end if;
  select count(*) into v_n from public.pedidos p where p.tienda_id = v_t.id and p.created_at > now() - interval '1 day';
  if v_n >= 500 then raise exception 'DEMASIADOS_PEDIDOS' using errcode = 'P0001'; end if;

  begin
    for r in
      select x.producto_id, btrim(coalesce(x.variante, '')) as variante, x.cantidad,
             pr.id as pid, pr.nombre, pr.precio, pr.oferta_pct, pr.oferta_hasta, pr.variantes, pr.activo
      from jsonb_to_recordset(p_items) as x(producto_id uuid, variante text, cantidad integer)
      left join public.productos pr on pr.id = x.producto_id and pr.tienda_id = v_t.id
    loop
      if r.pid is null or not r.activo then raise exception 'PRODUCTO_NO_DISPONIBLE' using errcode = 'P0001', detail = coalesce(r.producto_id::text, ''); end if;
      if r.cantidad is null or r.cantidad not between 1 and 20 then raise exception 'CANTIDAD_INVALIDA' using errcode = 'P0001'; end if;
      v_var := r.variante;
      if cardinality(r.variantes) = 0 then v_var := '';
      elsif not (v_var = any (r.variantes)) then raise exception 'VARIANTE_INVALIDA' using errcode = 'P0001', detail = r.pid::text; end if;
      v_precio := private.precio_vigente(r.precio, r.oferta_pct, r.oferta_hasta);
      select mp.precio, mp.nombre into v_pprom, v_pnom from private.mejor_promo(v_t.id, r.pid, r.cantidad, v_precio, v_cupon) mp;
      if v_pprom is not null then
        v_precio := v_pprom;
      else
        v_pnom := null;
      end if;
      v_sub := v_sub + v_precio * r.cantidad;
      v_lineas := v_lineas || jsonb_build_object('producto_id', r.pid, 'nombre', r.nombre, 'variante', v_var, 'cantidad', r.cantidad,
                    'precio', v_precio, 'precio_normal', private.precio_vigente(r.precio, r.oferta_pct, r.oferta_hasta), 'promocion', v_pnom);
    end loop;
  exception when invalid_text_representation or numeric_value_out_of_range or datatype_mismatch or invalid_parameter_value then
    raise exception 'CARRITO_INVALIDO' using errcode = 'P0001';
  end;

  -- No se puede pedir más de lo que hay (si el vendedor controla el stock de ese producto).
  if exists (
    select 1 from (select (l->>'producto_id')::uuid as pid, sum((l->>'cantidad')::integer) as q from jsonb_array_elements(v_lineas) l group by 1) a
    join public.productos pr on pr.id = a.pid where pr.stock is not null and a.q > pr.stock) then
    raise exception 'SIN_STOCK' using errcode = 'P0001';
  end if;

  begin
    update public.tienda_privado tp set contador_pedidos = tp.contador_pedidos + 1 where tp.tienda_id = v_t.id returning tp.contador_pedidos into v_num;
    insert into public.pedidos (id, tienda_id, numero, clave_cliente, comprador_nombre, comprador_tel, entrega_modo, direccion, pago_preferido, nota, idioma, moneda, subtotal)
    values (v_id, v_t.id, v_num, p_clave, v_nombre, v_tel, p_entrega, case when p_entrega = 'domicilio' then v_dir else '' end, p_pago, v_nota, v_idioma, v_t.moneda, v_sub);
    insert into public.pedido_items (pedido_id, tienda_id, producto_id, nombre, variante, cantidad, precio_unitario, total, precio_normal, promocion)
    select v_id, v_t.id, l.producto_id, l.nombre, l.variante, l.cantidad, l.precio, l.precio * l.cantidad, l.precio_normal, l.promocion
    from jsonb_to_recordset(v_lineas) as l(producto_id uuid, nombre text, variante text, cantidad integer, precio numeric, precio_normal numeric, promocion text);
  exception when unique_violation then
    select p.* into v_prev from public.pedidos p where p.clave_cliente = p_clave;
    if found and v_prev.tienda_id = v_t.id then
      return jsonb_build_object('id', v_prev.id, 'numero', v_prev.numero, 'subtotal', v_prev.subtotal, 'moneda', v_prev.moneda, 'repetido', true);
    end if;
    raise;
  end;
  return jsonb_build_object('id', v_id, 'numero', v_num, 'subtotal', v_sub, 'moneda', v_t.moneda, 'repetido', false);
end $function$;

revoke all on function public.crear_pedido(text, uuid, jsonb, text, text, text, text, text, text, text, text) from public;
grant execute on function public.crear_pedido(text, uuid, jsonb, text, text, text, text, text, text, text, text) to anon, authenticated, service_role;
revoke all on function public.promociones_publicas(text) from public;
grant execute on function public.promociones_publicas(text) to anon, authenticated, service_role;
