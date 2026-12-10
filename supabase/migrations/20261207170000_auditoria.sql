-- Registro de operaciones (secciones 21 y 27).
-- Cada alta, cambio o baja en las tablas clave guarda quién lo hizo (usuario que inició sesión),
-- cuándo y los datos del registro. Solo la dueña ve su registro; nadie puede editarlo ni borrarlo desde la app.

create table if not exists public.auditoria (
  id bigint generated always as identity primary key,
  tienda_id uuid not null,
  usuario uuid,
  tabla text not null,
  operacion text not null check (operacion in ('insert', 'update', 'delete')),
  registro_id text,
  datos jsonb,
  created_at timestamptz not null default now()
);

create index if not exists auditoria_tienda_fecha_idx on public.auditoria (tienda_id, created_at desc);

alter table public.auditoria enable row level security;

drop policy if exists auditoria_duena_ver on public.auditoria;
create policy auditoria_duena_ver on public.auditoria
  for select to authenticated
  using (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())));

revoke all on public.auditoria from anon, authenticated;
grant select on public.auditoria to authenticated;

create or replace function private.registrar_auditoria()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_fila jsonb; v_tienda uuid; v_id text;
begin
  if tg_op = 'DELETE' then
    v_fila := to_jsonb(old);
  else
    v_fila := to_jsonb(new);
  end if;
  v_tienda := (v_fila->>'tienda_id')::uuid;
  v_id := v_fila->>'id';
  if v_tienda is null then return coalesce(new, old); end if;

  insert into public.auditoria (tienda_id, usuario, tabla, operacion, registro_id, datos)
  values (v_tienda, (select auth.uid()), tg_table_name, lower(tg_op), v_id,
          case when tg_op = 'UPDATE' then jsonb_build_object('antes', to_jsonb(old), 'despues', to_jsonb(new)) else v_fila end);
  return coalesce(new, old);
end;
$$;

revoke all on function private.registrar_auditoria() from public, anon, authenticated;

drop trigger if exists auditoria_pedidos on public.pedidos;
create trigger auditoria_pedidos after insert or update or delete on public.pedidos
  for each row execute function private.registrar_auditoria();
drop trigger if exists auditoria_productos on public.productos;
create trigger auditoria_productos after update or delete on public.productos
  for each row execute function private.registrar_auditoria();
drop trigger if exists auditoria_caja on public.caja_movimientos;
create trigger auditoria_caja after insert or update or delete on public.caja_movimientos
  for each row execute function private.registrar_auditoria();
drop trigger if exists auditoria_gastos on public.gastos;
create trigger auditoria_gastos after insert or update or delete on public.gastos
  for each row execute function private.registrar_auditoria();
drop trigger if exists auditoria_mercaderia on public.mercaderia_entradas;
create trigger auditoria_mercaderia after insert or update or delete on public.mercaderia_entradas
  for each row execute function private.registrar_auditoria();
drop trigger if exists auditoria_devoluciones on public.devoluciones;
create trigger auditoria_devoluciones after insert or update or delete on public.devoluciones
  for each row execute function private.registrar_auditoria();
drop trigger if exists auditoria_promociones on public.promociones;
create trigger auditoria_promociones after insert or update or delete on public.promociones
  for each row execute function private.registrar_auditoria();
drop trigger if exists auditoria_cuentas on public.cuentas_por_cobrar;
create trigger auditoria_cuentas after insert or update or delete on public.cuentas_por_cobrar
  for each row execute function private.registrar_auditoria();
drop trigger if exists auditoria_abonos on public.abonos_cuentas;
create trigger auditoria_abonos after insert or update or delete on public.abonos_cuentas
  for each row execute function private.registrar_auditoria();
drop trigger if exists auditoria_entregas on public.entregas;
create trigger auditoria_entregas after update or delete on public.entregas
  for each row execute function private.registrar_auditoria();
