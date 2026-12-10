-- Registro de accesos por dispositivo (sección 30).
-- Cada dispositivo con sesión queda una vez en la lista; al volver a entrar solo se actualiza la última vez.
-- Cada cuenta solo ve sus propios dispositivos.

create table if not exists public.accesos_dispositivos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  dispositivo text not null check (char_length(dispositivo) between 1 and 200),
  primer_acceso timestamptz not null default now(),
  ultimo_acceso timestamptz not null default now(),
  unique (user_id, dispositivo)
);

alter table public.accesos_dispositivos enable row level security;

drop policy if exists accesos_propios on public.accesos_dispositivos;
create policy accesos_propios on public.accesos_dispositivos
  for select to authenticated
  using (user_id = (select auth.uid()));

revoke all on public.accesos_dispositivos from anon, authenticated;
grant select on public.accesos_dispositivos to authenticated;

create or replace function public.registrar_acceso(p_dispositivo text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  u uuid := auth.uid();
  d text := left(btrim(coalesce(p_dispositivo, '')), 200);
begin
  if u is null then
    raise exception 'SIN_SESION' using errcode = 'P0001';
  end if;
  if d = '' then
    d := 'Dispositivo sin nombre';
  end if;
  insert into public.accesos_dispositivos (user_id, dispositivo)
  values (u, d)
  on conflict (user_id, dispositivo) do update set ultimo_acceso = now();
end
$$;

revoke all on function public.registrar_acceso(text) from public, anon;
grant execute on function public.registrar_acceso(text) to authenticated;
