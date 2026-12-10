-- Ficha de cada clienta (sección 12).
-- La clave es el teléfono (solo dígitos). Las clientas sin teléfono no tienen ficha guardada todavía.
-- Pedidos y saldo se calculan desde pedidos y cuentas_por_cobrar.

create table if not exists public.fichas_clientas (
  id uuid primary key default gen_random_uuid(),
  tienda_id uuid not null references public.tiendas(id) on delete cascade,
  telefono text not null check (telefono ~ '^[0-9]{7,15}$'),
  nombre text check (nombre is null or char_length(nombre) <= 80),
  direccion text check (direccion is null or char_length(direccion) <= 200),
  ciudad text check (ciudad is null or char_length(ciudad) <= 80),
  observaciones text check (observaciones is null or char_length(observaciones) <= 300),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tienda_id, telefono)
);

alter table public.fichas_clientas enable row level security;

drop policy if exists fichas_clientas_duena_todo on public.fichas_clientas;
create policy fichas_clientas_duena_todo on public.fichas_clientas
  for all to authenticated
  using (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())))
  with check (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())));

revoke all on public.fichas_clientas from anon;
