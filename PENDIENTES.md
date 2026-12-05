# Ventas Link — pendientes para continuar

Última actualización: 2026-12-04

## Estado del código
- Todo el código está guardado y subido a GitHub (último cambio: `c991bfa`).
- Planes: solo dos, Ventas Link mensual ($4.99) y anual ($59.88), con prueba de 7 días.
- Editor de fotos: etiquetas con posición (arriba/centro/abajo) y texto libre.

## Netlify (publicar la versión nueva)
- Sitio: grand-halva-1b3001 (https://grand-halva-1b3001.netlify.app), SSO activado.
- Los últimos cambios aparecen como "Skipped" (omitidos). Revisar "Build settings → Ignore" y luego "Trigger deploy".
- Pendiente: revisar que el acceso público no pida inicio de sesión de equipo.

## Correo de entrada (enlace mágico)
- Plan elegido: Brevo gratis + correo ventaslinksoporte@gmail.com como remitente.
- Parte A/B/C: pendiente (crear cuenta Brevo, verificar remitente, generar clave SMTP).
- Parte D: pegar en Supabase (Autenticación → Notificaciones → Correos electrónicos → Configuración SMTP) los datos de Brevo. Las claves solo las pega el dueño.
- Parte E: pendiente. Plantilla "Enlace mágico": asunto "Tu enlace para entrar a Ventas Link" y cuerpo con el botón {{ .ConfirmationURL }}.
- Límite de correos por hora: subir a 30 en Autenticación → Límites de velocidad.
- Parte F: prueba de entrada con correo propio (revisar Spam).

## Dominio
- Pendiente elegir y comprar un .com barato (Porkbun, OVHcloud o Namecheap).
- Descartado: .es (requisitos de España) y .click (mala fama en correos).
- Cuando esté comprado: conectar el dominio a Netlify y actualizar la URL de Supabase (Autenticación → Configuración de URL).

## Hotmart
- Webhook pendiente de probar con una compra o un evento de prueba.
- Revisar en Supabase la tabla de eventos de Hotmart y los registros de la función hotmart-webhook.

## Pendientes generales
- Probar la app en un celular real.
- Revisión legal de términos y privacidad antes de cobrar.
