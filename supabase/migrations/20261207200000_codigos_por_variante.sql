-- Código de barras por variante (talla o color) — sección 25.
-- Un código por producto y variante. El código debe ser único en toda la tienda
-- (la app revisa también los códigos de producto antes de guardar).

create table if not exists public.codigos_variantes (
  id uuid primary key default gen_random_uuid(),
  tienda_id uuid not null references public.tiendas(id) on delete cascade,
  producto_id uuid not null references public.productos(id) on delete cascade,
  variante text not null check (char_length(variante) between 1 and 60),
  codigo text not null check (codigo ~ '^[A-Z0-9\-]{3,40}$'),
  created_at timestamptz not null default now(),
  unique (tienda_id, codigo),
  unique (tienda_id, producto_id, variante)
);

alter table public.codigos_variantes enable row level security;

drop policy if exists codigos_variantes_duena_todo on public.codigos_variantes;
create policy codigos_variantes_duena_todo on public.codigos_variantes
  for all to authenticated
  using (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())))
  with check (tienda_id = (select t.id from public.tiendas t where t.owner_id = (select auth.uid())));

revoke all on public.codigos_variantes from anon;
