-- Notificaciones del panel privado (sección 22).
-- Se calculan al abrir el panel: solo devuelve lo que pide atención (cantidad > 0).
-- No envía avisos al celular; eso requeriría un servicio de notificaciones aparte.

create or replace function public.notificaciones()
returns table (tipo text, titulo text, cantidad integer, ruta text)
language plpgsql
stable
set search_path = public
as $$
declare
  v_t uuid; v_ayer date := (now() at time zone 'America/Guayaquil')::date - 1;
begin
  select t.id into v_t from public.tiendas t where t.owner_id = (select auth.uid());
  if v_t is null then raise exception 'SIN_TIENDA' using errcode = 'P0001'; end if;

  return query
  select x.tipo, x.titulo, x.cantidad, x.ruta from (
    select 'nuevos_pedidos'::text as tipo, 'Pedidos nuevos por confirmar'::text as titulo,
           (select count(*) from public.pedidos p where p.tienda_id = v_t and p.estado = 'solicitado')::integer as cantidad,
           'pedidos.html'::text as ruta
    union all
    select 'pagos_recibidos', 'Pagos recibidos en los últimos 3 días',
           (select count(*) from public.pedidos p where p.tienda_id = v_t and p.pagado_at >= now() - interval '3 days')::integer,
           'pedidos.html'
    union all
    select 'pedidos_pendientes', 'Pedidos confirmados que aún no están pagados',
           (select count(*) from public.pedidos p where p.tienda_id = v_t and p.estado = 'confirmado')::integer,
           'pedidos.html'
    union all
    select 'pedidos_enviados', 'Pedidos enviados que aún no se entregan',
           (select count(*) from public.entregas e where e.tienda_id = v_t and e.estado_entrega = 'enviado')::integer,
           'entregas.html'
    union all
    select 'agotados', 'Productos agotados',
           (select count(*) from public.productos pr where pr.tienda_id = v_t and pr.activo and pr.stock = 0)::integer,
           'inventario.html'
    union all
    select 'inventario_bajo', 'Productos con inventario bajo (1 a 3 unidades)',
           (select count(*) from public.productos pr where pr.tienda_id = v_t and pr.activo and pr.stock between 1 and 3)::integer,
           'inventario.html'
    union all
    select 'cuentas_vencidas', 'Cuentas por cobrar vencidas',
           (select count(*) from public.cuentas_cobrar_resumen c where c.tienda_id = v_t and c.estado = 'vencido')::integer,
           'cuentas.html'
    union all
    select 'devoluciones', 'Devoluciones de los últimos 7 días',
           (select count(*) from public.devoluciones d where d.tienda_id = v_t and d.fecha >= (now() at time zone 'America/Guayaquil')::date - 7)::integer,
           'inventario.html'
    union all
    select 'cierre_pendiente', 'Falta el cierre de caja de ayer',
           (case when (exists (select 1 from public.pedidos p where p.tienda_id = v_t and p.pagado_at is not null
                         and (p.pagado_at at time zone 'America/Guayaquil')::date = v_ayer)
                    or exists (select 1 from public.caja_movimientos m where m.tienda_id = v_t and m.fecha = v_ayer))
                  and not exists (select 1 from public.caja_cierres c where c.tienda_id = v_t and c.fecha = v_ayer)
            then 1 else 0 end)::integer,
           'caja.html'
  ) x
  where x.cantidad > 0;
end;
$$;

revoke all on function public.notificaciones() from public, anon;
grant execute on function public.notificaciones() to authenticated, service_role;
