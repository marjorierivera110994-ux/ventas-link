-- Sin pruebas gratis: nadie puede activar la prueba de 7 días. Todo pago va por Hotmart.
-- La función iniciar_prueba se conserva, pero ya no se puede ejecutar desde la app.
revoke execute on function public.iniciar_prueba(text) from authenticated;
