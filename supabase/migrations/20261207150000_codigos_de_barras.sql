-- Códigos de barras por producto (sección 25).
-- Cada código es único dentro de la tienda. Las variantes (talla, color) comparten el código del producto
-- por ahora; un código propio por variante requiere una tabla de variantes (pendiente).

alter table public.productos
  add column if not exists codigo_barras text
  check (codigo_barras is null or char_length(codigo_barras) between 3 and 40);

create unique index if not exists productos_codigo_barras_unico
  on public.productos (tienda_id, codigo_barras) where codigo_barras is not null;
