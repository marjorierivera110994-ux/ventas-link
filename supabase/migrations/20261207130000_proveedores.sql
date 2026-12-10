-- Proveedores (sección 20).
-- Cada proveedor tiene su ficha (nombre, teléfono, dirección, observaciones).
-- Compras, productos y valores pendientes se calculan desde mercaderia_entradas,
-- que guarda el nombre del proveedor en el campo proveedor.

create table if not exists public.proveedores (
  id uuid primary key default gen_random_uuid(),
  tienda_id uuid not null references public.tiendas(id) on delete cascade,
  nombre text not null check (char_length(btrim(nombre)) between 1 and 80),
  telefono text check (telefono is null or char_length(telefono) <= 20),
  direccion text check (direccion is null or char_length(direccion) <= 200),
  observaciones text check (observaciones is null or char_length(observaciones) <= 300),
  created_at timestamptz not null default now()
);

create unique index if not exists proveedores_nombre_unico
  on public.proveedores (tienda_id, lower(btrim(nombre)));

alter table public.proveedores enable row level security;

drop policy if exists proveedores_duena_todo on public.proveedores;
create policy proveedores_duena_todo on public.proveedores
  for all to authenticated
  using (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())))
  with check (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())));

revoke all on public.proveedores from anon;
