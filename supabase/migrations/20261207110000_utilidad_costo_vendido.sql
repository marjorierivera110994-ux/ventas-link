-- Utilidad estimada correcta (sección 29).
-- Antes: utilidad = cobrado - compras - gastos (las compras se tomaban como gasto).
-- Ahora:  utilidad = ventas cobradas - devoluciones reembolsadas - costo de lo vendido - gastos.
-- Las compras de mercadería NO restan utilidad: aumentan inventario y bajan caja al pagarse.
-- El costo de lo vendido = unidades vendidas x costo promedio del producto (ver ganancias_por_producto).
-- Abonos y otros ingresos/egresos de caja NO entran a la utilidad (son cobros de crédito o movimientos de caja).

create or replace function public.calcular_cierre_mensual(p_anio integer, p_mes integer)
returns jsonb
language plpgsql
stable
set search_path = public
as $$
declare
  v_t uuid; v_ini date; v_fin date; v_saldo_ini numeric; v_total_ventas numeric; v_ventas numeric; v_pend numeric;
  v_compras numeric; v_gastos numeric; v_oi numeric; v_oe numeric; v_dias int; v_saldo numeric;
  v_devol numeric; v_costo numeric; v_utilidad numeric;
begin
  select t.id into v_t from public.tiendas t where t.owner_id = (select auth.uid());
  if v_t is null then raise exception 'SIN_TIENDA' using errcode = 'P0001'; end if;
  if p_mes is null or p_mes < 1 or p_mes > 12 or p_anio is null or p_anio < 2020 or p_anio > 2100 then
    raise exception 'FECHA_INVALIDA' using errcode = 'P0001';
  end if;
  v_ini := make_date(p_anio, p_mes, 1);
  v_fin := (v_ini + interval '1 month')::date;

  -- Saldo inicial = saldo final del último cierre diario anterior al mes (0 si no hay).
  select c.saldo_final into v_saldo_ini from public.caja_cierres c
   where c.tienda_id = v_t and c.fecha < v_ini order by c.fecha desc limit 1;
  v_saldo_ini := coalesce(v_saldo_ini, 0);

  -- Ventas del mes: total de pedidos creados (sin cancelados) y las ya cobradas (pagado en el mes).
  select coalesce(sum(p.subtotal), 0) into v_total_ventas from public.pedidos p
   where p.tienda_id = v_t and p.estado <> 'cancelado'
     and (p.created_at at time zone 'America/Guayaquil')::date >= v_ini and (p.created_at at time zone 'America/Guayaquil')::date < v_fin;
  select coalesce(sum(p.subtotal), 0) into v_ventas from public.pedidos p
   where p.tienda_id = v_t and p.estado in ('pagado','entregado') and p.pagado_at is not null
     and (p.pagado_at at time zone 'America/Guayaquil')::date >= v_ini and (p.pagado_at at time zone 'America/Guayaquil')::date < v_fin;
  select coalesce(sum(p.subtotal), 0) into v_pend from public.pedidos p
   where p.tienda_id = v_t and p.estado in ('solicitado','confirmado')
     and (p.created_at at time zone 'America/Guayaquil')::date >= v_ini and (p.created_at at time zone 'America/Guayaquil')::date < v_fin;

  -- Movimientos de caja del mes (solo pagados de verdad).
  select coalesce(sum(m.monto) filter (where m.categoria = 'compra'), 0),
         coalesce(sum(m.monto) filter (where m.categoria = 'gasto'), 0),
         coalesce(sum(m.monto) filter (where m.categoria = 'otro_ingreso'), 0),
         coalesce(sum(m.monto) filter (where m.categoria = 'otro_egreso'), 0),
         coalesce(sum(m.monto) filter (where m.categoria = 'otro_egreso' and m.concepto like 'Devolución pedido%'), 0)
    into v_compras, v_gastos, v_oi, v_oe, v_devol
    from public.caja_movimientos m where m.tienda_id = v_t and m.fecha >= v_ini and m.fecha < v_fin;

  -- Costo de lo vendido: unidades pagadas en el mes x costo promedio del producto.
  with vend as (
    select pi.producto_id as pid, sum(pi.cantidad) as uds
    from public.pedido_items pi
    join public.pedidos p on p.id = pi.pedido_id
    where p.tienda_id = v_t and p.estado in ('pagado','entregado') and p.pagado_at is not null
      and (p.pagado_at at time zone 'America/Guayaquil')::date >= v_ini
      and (p.pagado_at at time zone 'America/Guayaquil')::date < v_fin
      and pi.producto_id is not null
    group by pi.producto_id
  ),
  cost as (
    select me.producto_id as pid, sum(me.costo_total) / nullif(sum(me.cantidad), 0) as cprom
    from public.mercaderia_entradas me
    where me.tienda_id = v_t and me.cantidad > 0
    group by me.producto_id
  )
  select coalesce(sum(v.uds * coalesce(c.cprom, 0)), 0) into v_costo
    from vend v left join cost c on c.pid = v.pid;

  select count(*) into v_dias from public.caja_cierres c where c.tienda_id = v_t and c.fecha >= v_ini and c.fecha < v_fin;

  v_saldo := v_saldo_ini + v_ventas + v_oi - v_compras - v_gastos - v_oe;
  v_utilidad := v_ventas - v_devol - v_costo - v_gastos;

  return jsonb_build_object(
    'anio', p_anio, 'mes', p_mes,
    'saldo_inicial', v_saldo_ini,
    'total_ventas', v_total_ventas,
    'ventas_cobradas', v_ventas,
    'devoluciones_reembolsadas', v_devol,
    'costo_vendido', round(v_costo, 2),
    'total_compras', v_compras,
    'total_gastos', v_gastos,
    'ingresos_adicionales', v_oi,
    'egresos_adicionales', v_oe,
    'cuentas_pendientes', v_pend,
    'dias_registrados', v_dias,
    'utilidad_estimada', round(v_utilidad, 2),
    'saldo_final', v_saldo);
end $$;

create or replace function public.calcular_cierre_anual(p_anio integer)
returns jsonb
language plpgsql
stable
set search_path = public
as $$
declare
  v_meses jsonb := '[]'::jsonb; v_m jsonb; v_mes int;
  v_saldo_ini numeric; v_saldo_fin numeric; v_ventas numeric := 0; v_total_ventas numeric := 0; v_compras numeric := 0;
  v_gastos numeric := 0; v_oi numeric := 0; v_oe numeric := 0; v_pend numeric := 0;
  v_devol numeric := 0; v_costo numeric := 0; v_utilidad numeric := 0;
begin
  if p_anio is null or p_anio < 2020 or p_anio > 2100 then raise exception 'FECHA_INVALIDA' using errcode = 'P0001'; end if;
  for v_mes in 1..12 loop
    v_m := public.calcular_cierre_mensual(p_anio, v_mes);
    v_meses := v_meses || jsonb_build_array(v_m);
    if v_mes = 1 then v_saldo_ini := (v_m->>'saldo_inicial')::numeric; end if;
    v_saldo_fin := (v_m->>'saldo_final')::numeric;
    v_total_ventas := v_total_ventas + (v_m->>'total_ventas')::numeric;
    v_ventas := v_ventas + (v_m->>'ventas_cobradas')::numeric;
    v_devol := v_devol + (v_m->>'devoluciones_reembolsadas')::numeric;
    v_costo := v_costo + (v_m->>'costo_vendido')::numeric;
    v_compras := v_compras + (v_m->>'total_compras')::numeric;
    v_gastos := v_gastos + (v_m->>'total_gastos')::numeric;
    v_oi := v_oi + (v_m->>'ingresos_adicionales')::numeric;
    v_oe := v_oe + (v_m->>'egresos_adicionales')::numeric;
    v_pend := v_pend + (v_m->>'cuentas_pendientes')::numeric;
    v_utilidad := v_utilidad + (v_m->>'utilidad_estimada')::numeric;
  end loop;
  return jsonb_build_object(
    'anio', p_anio,
    'saldo_inicial', v_saldo_ini,
    'total_ventas', v_total_ventas,
    'ventas_cobradas', v_ventas,
    'devoluciones_reembolsadas', v_devol,
    'costo_vendido', round(v_costo, 2),
    'total_compras', v_compras,
    'total_gastos', v_gastos,
    'total_ingresos', v_ventas + v_oi,
    'total_egresos', v_compras + v_gastos + v_oe,
    'cuentas_pendientes', v_pend,
    'utilidad_estimada', round(v_utilidad, 2),
    'saldo_final', v_saldo_fin,
    'meses', v_meses);
end $$;

revoke all on function public.calcular_cierre_mensual(integer, integer) from public, anon;
grant execute on function public.calcular_cierre_mensual(integer, integer) to authenticated, service_role;
revoke all on function public.calcular_cierre_anual(integer) from public, anon;
grant execute on function public.calcular_cierre_anual(integer) to authenticated, service_role;
