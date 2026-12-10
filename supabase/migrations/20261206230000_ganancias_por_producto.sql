-- Ganancias por producto (sección 17).
-- Método de costo: costo promedio ponderado = costo total de todas las compras
-- registradas en mercaderia_entradas / unidades compradas.
-- Ventas = pedidos pagados o entregados con fecha de pago en el rango (hora Guayaquil).
-- Devoluciones y ajustes manuales de stock NO cambian este cálculo (pendiente).

create or replace function public.ganancias_por_producto(p_desde date, p_hasta date)
returns table (
  producto_id uuid,
  nombre text,
  unidades integer,
  ventas numeric,
  costo_promedio numeric,
  costo_vendido numeric,
  ganancia numeric,
  tiene_costo boolean
)
language plpgsql
set search_path = public
as $$
declare v_t uuid;
begin
  select t.id into v_t from public.tiendas t where t.owner_id = (select auth.uid());
  if v_t is null then raise exception 'SIN_TIENDA' using errcode = 'P0001'; end if;
  if p_desde is null or p_hasta is null or p_hasta < p_desde then
    raise exception 'FECHAS_INVALIDAS' using errcode = 'P0001';
  end if;

  return query
  with vendido as (
    select pi.producto_id as pid,
           sum(pi.cantidad)::int as uds,
           sum(pi.total) as vta
    from public.pedido_items pi
    join public.pedidos p on p.id = pi.pedido_id
    where p.tienda_id = v_t
      and p.estado in ('pagado', 'entregado')
      and p.pagado_at is not null
      and (p.pagado_at at time zone 'America/Guayaquil')::date between p_desde and p_hasta
      and pi.producto_id is not null
    group by pi.producto_id
  ),
  costo as (
    select me.producto_id as pid,
           sum(me.costo_total) / nullif(sum(me.cantidad), 0) as cprom
    from public.mercaderia_entradas me
    where me.tienda_id = v_t and me.cantidad > 0
    group by me.producto_id
  )
  select v.pid,
         pr.nombre,
         v.uds,
         round(v.vta, 2),
         round(c.cprom, 2),
         round(coalesce(c.cprom, 0) * v.uds, 2),
         round(v.vta - coalesce(c.cprom, 0) * v.uds, 2),
         c.cprom is not null
  from vendido v
  left join costo c on c.pid = v.pid
  left join public.productos pr on pr.id = v.pid
  order by round(v.vta - coalesce(c.cprom, 0) * v.uds, 2) desc;
end;
$$;

revoke all on function public.ganancias_por_producto(date, date) from public, anon;
grant execute on function public.ganancias_por_producto(date, date) to authenticated, service_role;
