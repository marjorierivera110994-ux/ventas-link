-- Configuración general de la tienda (sección 28).
-- Nombre, descripción, WhatsApp, horario, moneda, pagos, entregas ya existían en tiendas.
-- Aquí se agregan correo de contacto, dirección y políticas de cambios y devoluciones.
-- La edición la hace la dueña con la política tiendas_editar (solo su propia tienda).

alter table public.tiendas
  add column if not exists correo_contacto text check (correo_contacto is null or char_length(correo_contacto) <= 120),
  add column if not exists direccion text check (direccion is null or char_length(direccion) <= 200),
  add column if not exists politica_cambios text check (politica_cambios is null or char_length(politica_cambios) <= 1000),
  add column if not exists politica_devoluciones text check (politica_devoluciones is null or char_length(politica_devoluciones) <= 1000);
