-- Conexión con Hotmart: cada aviso de pago se guarda una sola vez y activa o quita el plan.
-- Solo el servidor (la función hotmart-webhook con la clave de servicio) puede usar esto.

-- 1) Registro de avisos recibidos. La transacción de Hotmart es la llave: si llega dos veces, no se aplica dos veces.
create table private.hotmart_eventos (
  transaccion  text primary key,
  evento       text not null,
  correo       text,
  resultado    text not null,
  recibido_en  timestamptz not null default now()
);
alter table private.hotmart_eventos enable row level security;
revoke all on private.hotmart_eventos from public, anon, authenticated;

-- 2) Aplica un pago o un reembolso a la tienda cuyo dueño tiene ese correo.
create or replace function public.hotmart_aplicar(
  p_transaccion text, p_evento text, p_correo text, p_accion text, p_dias int
) returns text
language plpgsql security definer set search_path = '' as $$
declare v_uid uuid; v_tienda uuid; v_res text;
begin
  insert into private.hotmart_eventos (transaccion, evento, correo, resultado)
  values (p_transaccion, p_evento, lower(p_correo), 'PROCESANDO')
  on conflict (transaccion) do nothing;
  if not found then return 'DUPLICADO'; end if;

  select u.id into v_uid from auth.users u where lower(u.email) = lower(p_correo) limit 1;
  if v_uid is null then v_res := 'SIN_CUENTA'; end if;

  if v_res is null then
    select t.id into v_tienda from public.tiendas t where t.owner_id = v_uid;
    if v_tienda is null then v_res := 'SIN_TIENDA'; end if;
  end if;

  if v_res is null and p_accion = 'activar' then
    update public.suscripciones
       set plan_pagado = 'profesional',
           pagado_hasta = greatest(coalesce(pagado_hasta, now()), now()) + make_interval(days => p_dias)
     where tienda_id = v_tienda;
    v_res := 'ACTIVADO';
  elsif v_res is null and p_accion = 'quitar' then
    update public.suscripciones set pagado_hasta = now() where tienda_id = v_tienda and plan_pagado is not null;
    v_res := 'QUITADO';
  end if;

  update private.hotmart_eventos set resultado = coalesce(v_res, 'IGNORADO') where transaccion = p_transaccion;
  return coalesce(v_res, 'IGNORADO');
end $$;

revoke execute on function public.hotmart_aplicar(text, text, text, text, int) from public, anon, authenticated;
grant execute on function public.hotmart_aplicar(text, text, text, text, int) to service_role;
