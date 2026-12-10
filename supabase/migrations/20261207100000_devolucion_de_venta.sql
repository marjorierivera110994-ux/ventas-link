-- Devolución ligada a una venta (sección 18).
-- - Solo se puede devolver lo que ese pedido vendió, y no más de lo vendido.
-- - Si el producto vuelve bueno, suma al stock. Si está dañado, no suma.
-- - Si se devuelve dinero, sale de caja como otro egreso (el día de hoy, hora Guayaquil).

alter table public.devoluciones
  add column if not exists reembolso numeric(12,2) not null default 0;

alter table public.devoluciones
  drop constraint if exists devoluciones_reembolso_check;
alter table public.devoluciones
  add constraint devoluciones_reembolso_check check (reembolso >= 0 and reembolso < 10000000);

create or replace function public.registrar_devolucion_venta(
  p_pedido uuid,
  p_producto uuid,
  p_cantidad integer,
  p_estado text,
  p_motivo text default '',
  p_reembolso numeric default 0,
  p_medio text default 'efectivo'
)
returns jsonb
language plpgsql
set search_path = public
as $$
declare
  v_t uuid; v_ped record; v_pr record;
  v_vendidas integer; v_ya integer; v_stock integer; v_reingresa boolean; v_id uuid;
  v_reemb numeric := round(coalesce(p_reembolso, 0), 2);
begin
  select t.id into v_t from public.tiendas t where t.owner_id = (select auth.uid());
  if v_t is null then raise exception 'SIN_TIENDA' using errcode = 'P0001'; end if;

  select * into v_ped from public.pedidos where id = p_pedido and tienda_id = v_t;
  if not found then raise exception 'PEDIDO_NO_ENCONTRADO' using errcode = 'P0001'; end if;
  if v_ped.estado not in ('pagado', 'entregado') then
    raise exception 'PEDIDO_NO_PAGADO' using errcode = 'P0001';
  end if;

  if p_estado is null or p_estado not in ('bueno', 'danado') then
    raise exception 'DEVOLUCION_ESTADO_INVALIDO' using errcode = 'P0001';
  end if;
  if p_cantidad is null or p_cantidad < 1 or p_cantidad > 999999 then
    raise exception 'CANTIDAD_INVALIDA' using errcode = 'P0001';
  end if;
  if v_reemb < 0 or v_reemb >= 10000000 then
    raise exception 'REEMBOLSO_INVALIDO' using errcode = 'P0001';
  end if;
  if p_medio is null or p_medio not in ('efectivo', 'transferencia', 'tarjeta', 'otro') then
    raise exception 'MEDIO_INVALIDO' using errcode = 'P0001';
  end if;

  select coalesce(sum(pi.cantidad), 0) into v_vendidas
    from public.pedido_items pi where pi.pedido_id = p_pedido and pi.producto_id = p_producto;
  if v_vendidas = 0 then raise exception 'PRODUCTO_NO_EN_PEDIDO' using errcode = 'P0001'; end if;

  select coalesce(sum(d.cantidad), 0) into v_ya
    from public.devoluciones d where d.pedido_id = p_pedido and d.producto_id = p_producto;
  if v_ya + p_cantidad > v_vendidas then
    raise exception 'CANTIDAD_MAYOR_A_VENDIDA' using errcode = 'P0001';
  end if;

  select pr.id, pr.stock into v_pr from public.productos pr where pr.id = p_producto and pr.tienda_id = v_t;
  if not found then raise exception 'PRODUCTO_NO_ENCONTRADO' using errcode = 'P0001'; end if;

  v_reingresa := p_estado = 'bueno' and v_pr.stock is not null;
  v_stock := v_pr.stock;
  if v_reingresa then
    v_stock := v_pr.stock + p_cantidad;
    update public.productos set stock = v_stock where id = p_producto and tienda_id = v_t;
  end if;

  insert into public.devoluciones (tienda_id, producto_id, pedido_id, cantidad, estado_producto, motivo, reembolso)
  values (v_t, p_producto, p_pedido, p_cantidad, p_estado, left(coalesce(p_motivo, ''), 300), v_reemb)
  returning id into v_id;

  if v_reemb > 0 then
    insert into public.caja_movimientos (tienda_id, fecha, tipo, categoria, medio, monto, concepto)
    values (v_t, (now() at time zone 'America/Guayaquil')::date, 'egreso', 'otro_egreso', p_medio, v_reemb,
            left('Devolución pedido #' || v_ped.numero, 120));
  end if;

  return jsonb_build_object('id', v_id, 'stock', v_stock, 'reingresado', v_reingresa, 'reembolso', v_reemb);
end;
$$;

revoke all on function public.registrar_devolucion_venta(uuid, uuid, integer, text, text, numeric, text) from public, anon;
grant execute on function public.registrar_devolucion_venta(uuid, uuid, integer, text, text, numeric, text) to authenticated, service_role;
