-- Ventas bajo pedido con autorización (sección 18 / pendientes).
-- Un producto marcado como bajo_pedido se puede vender aunque el stock no alcance.
-- El stock nunca baja de 0 al entregar (ya lo hace actualizar_estado_pedido con greatest(..., 0)).
-- Solo cambia la comprobación de SIN_STOCK dentro de crear_pedido: se omite para los productos marcados.

alter table public.productos add column if not exists bajo_pedido boolean not null default false;

do $$
declare
  d text;
  viejo text := 'join public.productos pr on pr.id = a.pid where pr.stock is not null and a.q > pr.stock';
  nuevo text := 'join public.productos pr on pr.id = a.pid where pr.stock is not null and not pr.bajo_pedido and a.q > pr.stock';
begin
  select pg_get_functiondef('public.crear_pedido(text,uuid,jsonb,text,text,text,text,text,text,text,text)'::regprocedure) into d;
  if position(viejo in d) = 0 then
    raise exception 'No se encontró la comprobación de stock en crear_pedido; revisar antes de aplicar.';
  end if;
  execute replace(d, viejo, nuevo);
end $$;
