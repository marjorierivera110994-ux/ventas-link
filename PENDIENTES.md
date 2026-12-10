# Ventas Link — pendientes para continuar

Última actualización: 2026-12-09

## PARA RETOMAR MAÑANA (lista corta, en orden)
0. Pendientes de hoy (2026-12-09), en orden:
   1. Cloudflare → DNS, corregir 3 registros de Resend (no borrar nada):
      - `reenviar._domainkey` → nombre `resend._domainkey`, TXT, contenido = clave DKIM completa copiada desde Resend (ahora tiene texto de instrucción, no la clave).
      - `enviar` → nombre `send`, CNAME a `send.forge.rmta.net`, estado Solo DNS (nube gris).
      - `rsend` → estado Solo DNS.
      - NO tocar MX de eforward, SPF (`v=spf1 include:spf.ef…`) ni `_dmarc`.
   2. Resend → Dominios → holaventaslink.com → Verify DNS Records. Anotar el estado (Verified / Pending / Failed).
   3. Supabase → Autenticación → Notificaciones → SMTP: confirmar puerto 587 guardado. Probar entrada por correo desde holaventaslink.com/entrar y revisar Resend → Emails y Auth Logs.
   4. Cuando el correo funcione: restablecer la contraseña de marjorierivera110994@gmail.com desde "¿Olvidaste tu contraseña?".
   5. Publicar los arreglos de código hechos hoy (mensajes de error de vl-datos.js, meta description de vista-pagina-ventas.html). Decidir: solo esos archivos o los 47 cambiados. Requiere tu OK.
   6. Namecheap: quitar la redirección holaventaslink.com → www (requiere tu login).
   7. Hotmart: enviarme el enlace de pago (PAGO_URL) y confirmar el hottok con un evento de prueba.
   8. Brevo: desactivar sus claves solo después de probar que Resend funciona.
   9. Supabase: decidir si subes de plan para activar "protección contra contraseñas filtradas" o lo dejas así.

### Estado real revisado 2026-12-10 (lectura, sin cambios en tus cuentas)
- DKIM: `resend._domainkey.holaventaslink.com` YA responde con la clave correcta (paso 1 hecho).
- `send.holaventaslink.com` y `rsend.holaventaslink.com`: NO responden todavía (no existen en DNS público). Revisar nombre (`send`, no `enviar`) y que estén guardados.
- Correo: los intentos de entrada de hoy (02:14, 02:17, 02:28 UTC) siguen fallando con "The holaventaslink.com domain is not verified". Falta el paso 2 (Verify DNS Records en Resend) y que `send`/`rsend` existan.
- Pendientes que yo NO puedo hacer (requieren tu login o tu permiso): Cloudflare, Resend, Supabase (SMTP y protección de contraseña), Namecheap, Hotmart (PAGO_URL), Brevo.
- Publicar: pendiente de tu OK (solo los 2 archivos o los 47).

## DETALLE (lista anterior, sin cambios)
1. Dominio holaventaslink.com: ya está ACTIVO en Cloudflare y conectado al Worker white-tree-31b7 (aparece como dominio de Producción; https://holaventaslink.com responde 200).
   - HECHO: Supabase → Authentication → URL Configuration → Site URL = https://holaventaslink.com (guardado, confirmado por Supabase).
   - Pendiente: Namecheap → quitar la redirección holaventaslink.com → http://www.holaventaslink.com/ (borrar requiere permiso explícito).
   - Pendiente de decisión: registros de estacionamiento en Cloudflare (A raíz 192.64.119.61 y CNAME www → parkingpage.namecheap.com). NO borrar los registros MX/TXT de correo.
2. Webhook Hotmart (la dueña lo está configurando): URL https://vqhkbijlnpjtklnlvvuf.supabase.co/functions/v1/hotmart-webhook. Eventos: Compra aprobada, Compra completada, Compra reembolsada, Contracargo. El hottok va SOLO en Supabase → Edge Functions → Secrets con nombre HOTTOK_SECRET (nunca en el chat). Confirmar con Logs de hotmart-webhook (200 = bien, 401 = hottok no coincide). Ya se probó: una clave falsa responde 401 (la función rechaza bien).
3. Entrar a la app: la cuenta de la dueña (marjorierivera110994@gmail.com) tiene que restablecer la contraseña ("¿Olvidaste tu contraseña?"); la app solo funciona en localhost:3000 desde esta computadora. Desde otros equipos hace falta publicar (pendiente permiso).
4. Tienda: la cuenta aún no tiene tienda (0 tiendas). Sin tienda no se puede probar caja, cierres, pedidos ni descargas.
5. Hecho hoy: selector de país/idioma/moneda con 243 países y 151 monedas (tienda-demo.html); la elección manual de la clienta gana sobre la tienda; botón Descargar Excel en Caja diaria y en Cierres mensual/anual; medio de pago por venta y ajustes autorizados (migración 20261208140000_caja_completa.sql, aplicada y guardada); página de ejemplo caja-ejemplo.html (solo muestra, no es real).
6. Pendientes de la dueña: enlace de pago de Hotmart (PAGO_URL); decidir publicar en Netlify (grand-halva-1b3001, SSO) o en otro lugar.
   - Revisado 2026-12-07: protección de contraseñas filtradas en Supabase aparece DESACTIVADA y el interruptor no se puede cambiar en el plan Free (dice "Configure in email provider"). Pendiente de decisión: subir de plan o dejarlo así.
   - Revisado 2026-12-07: registros de hotmart-webhook en la última hora = ninguno (no ha llegado ningún aviso de Hotmart). Para confirmar el hottok hace falta una compra de prueba o un envío de prueba desde Hotmart; luego revisar Edge Functions → hotmart-webhook → Logs (200 = bien).
7. Pendiente técnico: el registro de la dueña (onboarding) sigue con 9 países (requiere código de teléfono por país); idiomas siguen en español, inglés y portugués.

## Estado del código
- Todo el código está guardado y subido a GitHub (último cambio: `c991bfa`).
- Planes: solo dos, Ventas Link mensual ($4.99) y anual ($59.88), con prueba de 7 días.
- Editor de fotos: etiquetas con posición (arriba/centro/abajo) y texto libre.

## Netlify (publicar la versión nueva)
- Sitio: grand-halva-1b3001 (https://grand-halva-1b3001.netlify.app), SSO activado.
- Los últimos cambios aparecen como "Skipped" (omitidos). Revisar "Build settings → Ignore" y luego "Trigger deploy".
- Pendiente: revisar que el acceso público no pida inicio de sesión de equipo.

## Correo de entrada (enlace mágico)
- Plan elegido (2026-12-07): Resend (reemplaza a Brevo) con remitente hola@holaventaslink.com, usando el dominio verificado. La dueña conecta Resend ella misma; la clave de Resend solo se pega en Supabase, nunca en el chat.
- Parte A/B/C: pendiente (crear cuenta Brevo, verificar remitente, generar clave SMTP).
- Parte D: pegar en Supabase (Autenticación → Notificaciones → Correos electrónicos → Configuración SMTP) los datos de Brevo. Las claves solo las pega el dueño.
- Parte E: pendiente. Plantilla "Enlace mágico": asunto "Tu enlace para entrar a Ventas Link" y cuerpo con el botón {{ .ConfirmationURL }}.
- Límite de correos por hora: subir a 30 en Autenticación → Límites de velocidad.
- Parte F: prueba de entrada con correo propio (revisar Spam).

## Dominio
- COMPRADO: holaventaslink.com en Namecheap (primer año con código promocional; renovación de unos $12.08/año). Revisar fecha de renovación.
- Descartado: .es (requisitos de España) y .click (mala fama en correos).
- Cloudflare: dominio agregado (plan Free) y registros DNS confirmados.
- Servidores de nombres de Cloudflare (ponerlos en Namecheap → Manage → Nameservers → Custom DNS):
  - evan.ns.cloudflare.com
  - sima.ns.cloudflare.com
- PENDIENTE (siguiente paso): en Namecheap cambiar los servidores de nombres. Namecheap pidió iniciar sesión; el dueño debe entrar en el navegador y luego avisar "ya entré" para que se haga el cambio.
- Después: esperar a que Cloudflare marque el dominio como activo, luego conectar holaventaslink.com al Worker white-tree-31b7 (Workers & Pages → white-tree-31b7 → Settings → Domains & Routes).
- Después: actualizar la URL en Supabase (Autenticación → Configuración de URL) a https://holaventaslink.com.
- Pendiente: en Brevo, agregar hola@holaventaslink.com como remitente y poner los registros SPF, DKIM y DMARC en Namecheap.

## Caja diaria (hecho en base y pantalla, sin probar con datos reales)
- Base: migración `20261206120000_caja.sql` aplicada en Supabase (tablas caja_movimientos y caja_cierres con RLS; funciones calcular_caja y guardar_cierre_caja).
- Pantalla: `caja.html` (resumen del día, movimientos de compras/gastos/otros/capital, guardar cierre, cierres anteriores, imprimir).
- Regla: venta cobrada = pedido con pagado_at (estado pagado o entregado) del día. Pendientes y a crédito no suman.
- Hecho después (migración `20261208140000_caja_completa.sql`, aplicada): medio de pago por venta (pedidos.medio_cobro; al marcar pagado usa el medio que eligió el cliente); ajustes autorizados con historial (tabla caja_ajustes, sin editar ni borrar); cuadro de caja con ventas por medio y ajustes en el saldo. Link desde Mi cuenta ya existía.
- Falta: elegir el medio al marcar pagado (hoy toma el del cliente); reporte de inventario, clientes, compras; probar con ventas reales.

## Mercadería e historial de inventario (hecho en base y pantalla, sin probar con datos reales)
- Base: migración `mercaderia_entradas_historial` aplicada. Tablas mercaderia_entradas e inventario_movimientos (RLS). Un disparador en productos guarda cada cambio de stock (entrada, salida o ajuste) en el historial. Función registrar_entrada suma existencias y guarda el costo.
- Pantalla `mercaderia.html`: subir mercadería (producto, cantidad, costo, modelo o serie, pagado o no; si está pagado resta de la caja), estado de productos (PUBLICADO, PENDIENTE, SIN FOTO, AGOTADO) con botón Publicar, y entradas recientes. Enlace en Mi cuenta.
- Falta: subir la foto desde mercadería (hoy se hace en Mis productos); devoluciones; alertas de productos sin movimiento y de mercadería nueva; ventas bajo pedido con autorización; el historial no distingue ajustes manuales de ventas (ambos aparecen como salida o entrada).

## Alertas, devoluciones e historial (hecho en base y pantalla, sin probar con datos reales)
- Base: migración `devoluciones` aplicada. Tabla devoluciones y función registrar_devolucion: si el producto está bueno vuelve al stock; si está dañado no suma.
- `inventario.html` ahora tiene: alertas (agotados, pocas existencias, sin publicar, sin movimiento hace X días con selector de 7/15/30/60, mercadería nueva de los últimos 7 días), formulario de devolución e historial de existencias.
- Devolución ligada a la venta (sección 18): hecho. Migración `devolucion_de_venta` aplicada y guardada. Función registrar_devolucion_venta: solo devuelve lo que vendió ese pedido (suma las devoluciones anteriores), exige pedido pagado o entregado, y si hay reembolso crea una salida de caja (otro egreso) con la fecha de hoy. En inventario.html se elige el pedido y los productos salen de ese pedido. Sin pedido sigue la devolución suelta de antes.
- Ventas bajo pedido: HECHO (interruptor por producto en Inventario). Falta: el selector de días se guarda solo en esa pantalla, no en la base; probar con ventas reales.

## Gastos y compras pagadas o pendientes (sección 15 y 16; hecho en base y pantallas, sin probar con datos reales)
- Base: migración `gastos_y_compras_pagos` aplicada. Tabla gastos (categorías de la lista, estado pagado o pendiente). Funciones registrar_gasto y pagar_gasto. Compras: registrar_compra y pagar_compra, que guardan proveedor y estado de pago en mercaderia_entradas. Cada pago entra a caja una sola vez (columna gasto_id y restricción única).
- Pantallas: `gastos.html` (registrar, marcar pagado, filtros, totales) y `mercaderia.html` (campo proveedor, compras pendientes con botón Marcar pagada). Enlaces en Mi cuenta.
- Falta: tabla de proveedores (hoy es texto libre); fecha de pago de compras y gastos antiguos; cuentas por pagar como sección (sección 13 trata cuentas por cobrar, no por pagar).

## Cuentas por cobrar (sección 13; hecho en base y pantalla, sin probar con datos reales)
- Base: migración `cuentas_por_cobrar` aplicada. Tablas cuentas_por_cobrar y abonos_cuentas (RLS), vista cuentas_cobrar_resumen (saldo, abonado y estado: pendiente, abono parcial, vencido, pagado), funciones crear_cuenta_cobrar y registrar_abono (no deja abonar más del saldo; cada abono entra a caja como otro ingreso).
- Pantalla `cuentas.html`: nueva venta a crédito, filtros por estado, alertas de vencidas y de las que vencen en 3 días, abonos parciales. Enlace en Mi cuenta.
- Falta: vincular la venta a crédito con un pedido concreto (hoy es independiente); recordatorios por WhatsApp; abono que queda registrado como otro ingreso y no como cobro de crédito en el reporte.

## Control de entregas (sección 14; hecho en base y pantalla, sin probar con datos reales)
- Base: migración `control_de_entregas` aplicada. Columna pedidos.costo_envio (separada del valor de productos). Tabla entregas (una por pedido, creada sola al crear cada pedido) con estado por_preparar, preparado, enviado, entregado, no_entregado, responsable y observaciones. Función actualizar_entrega: si la entrega queda como entregado y el pedido estaba pagado, el pedido pasa a entregado y se descuenta el stock.
- Pantalla `entregas.html`: filtros por estado, datos del cliente y dirección, productos, cifras separadas (productos, envío, total), y guardar estado, responsable, costo de envío y observaciones. Enlace en Mi cuenta.
- Falta: probar con un pedido real; confirmar los valores de entrega_modo (retiro / domicilio) con los que guarda el catálogo; ruta de reparto o impresión de guía; aviso al cliente cuando el pedido sale.
- Pendiente de guardar localmente: las migraciones aplicadas por MCP (mercaderia_entradas_historial, devoluciones, gastos_y_compras_pagos, cuentas_por_cobrar, control_de_entregas, cierres_mensual_anual) todavía no están como archivos en supabase/migrations/.

## Clientas y estados de pedido (secciones 11 y 12)
- Sección 12, clientas: HECHO en lo principal. Tabla `fichas_clientas` (clave: teléfono, único por tienda) con dirección, ciudad, observaciones y nombre. `clientes.html` muestra lo que debe cada clienta (saldo de cuentas por cobrar), su ficha editable y su ciudad. Falta: clientas sin teléfono no tienen ficha; historial de compras dentro de la ficha.
- Sección 11, estados: Preparando y Enviado están en Entregas (por preparar, preparado, enviado, entregado, no entregado), y los avisos de pedidos nuevos y enviados ya aparecen en Avisos. Decisión tomada: el stock se descuenta al entregar, para no contar como vendido algo que luego se cancela. No se cambia.

## Tanda de pendientes (proveedores y mercadería)
- Proveedores: ya se pueden editar y borrar fichas (borrar no borra las compras). Mercadería sugiere los proveedores guardados al escribir.
- Hecho en la última tanda ("haz lo pendientes"):
  - Ventas bajo pedido: cada producto tiene la casilla "Vender aunque no haya stock (bajo pedido)" en Inventario. Migración `20261207190000_ventas_bajo_pedido.sql` aplicada.
  - Códigos de barras por variante (talla o color): tabla `codigos_variantes` (migración `20261207200000`) y `codigos.html` ya asigna, busca y quita códigos por variante. Falta probarlo con lector real.
  - Aviso de pendientes en Mi cuenta: la campana y "Notificaciones" muestran el número real de pendientes.
  - Logo y portada desde Configuración: subir, cambiar y quitar. Usa el bucket `media` y la misma compresión que las fotos de productos.
- Pendiente de esta lista: clientas con saldo y observaciones (parcial); estados Nuevo, Preparando y Enviado con aviso a la dueña; favoritos guardados en la cuenta de la clienta; notificaciones en el celular; roles de vendedoras (espera aprobación).

## Pagos y plan (decisión final: SIN pruebas gratis; cada cliente paga $4.99 al mes o $59.88 al año en Hotmart)
- HECHO: si alguien paga antes de crear su cuenta o su tienda, el pago se guarda como pendiente (`private.pagos_pendientes`) y se aplica solo al crear la tienda (disparador `tiendas_pagos_pendientes`). Migración `pagos_pendientes_hotmart` aplicada por MCP; falta guardar el archivo en la carpeta `supabase/migrations`.
- IMPORTANTE para las clientas: deben pagar en Hotmart con el **mismo correo** con el que crearon su cuenta.
- HECHO (versión 3 del aviso de pago en Supabase): si Hotmart avisa con monto $0, la app da solo 1 día de acceso (prueba). El primer cobro real suma 31 días del plan mensual, o 365 del anual. Así la prueba no regala un mes.
- PENDIENTE (tú): hacer una compra de prueba en Hotmart del plan mensual y ver si Hotmart avisa al empezar la prueba. Si no avisa, la persona quedará bloqueada ese día. Hay que confirmarlo antes de vender.
- HECHO: el aviso de Inicio muestra cuándo vence el acceso (cuando faltan 5 días o menos).
- HECHO: se quitó el permiso para activar la prueba (migración `20261208120000_sin_pruebas_gratis.sql`). El botón de Productos ahora dice "Ver planes", y el menú dice "Mi plan".
- HECHO: la administradora no se bloquea por el plan, para que revise toda la app.
- HECHO: la pantalla de entrada quitó el texto de "7 días gratis" y tiene un ojo para ver la contraseña.
- HECHO: las páginas de venta (`vista-pagina-ventas.html`, `onboarding-demo.html`) ya no dicen "7 días gratis"; los botones dicen "Crear mi tienda". HECHO: se quitaron las invitaciones con 30 días gratis (migración `20261208130000_quitar_invitaciones.sql`; código de `vl-datos.js`, `vl-registro.js` y `onboarding-demo.html` limpiado).
- HECHO: si el plan no está vigente, la app muestra "Para continuar usando tu tienda Ventas Link, debes realizar tu pago". Hoy no hay tiendas en la base, así que nadie queda bloqueado.
- PENDIENTE (tú): pasarme el enlace de pago de Hotmart para ponerlo en `PAGO_URL` de `app-vendedor.html`. Sin enlace, la pantalla de bloqueo no tiene botón de pago.
- PENDIENTE (tú): revisar en Hotmart que la compra de prueba no sume días dos veces, y que la compra aprobada sea la única que da acceso (ver la respuesta del webhook).
- Quedan textos de prueba gratis en las páginas de demostración (`onboarding-demo.html`, `mi-plan-demo.html`). No afectan a la app real, pero conviene cambiarlos antes de publicar.
- HECHO en la app: aviso en Inicio cuando el plan pagado vence en 5 días o menos. Sin probar en vivo.
- Aviso antes del cobro por correo: depende de Brevo.

## Seguridad de la base (revisión del asesor de Supabase)
- FALSA ALARMA (corregido): las funciones `admin_*` ya estaban protegidas por `private.exigir_admin()`, que solo deja pasar a las cuentas de `private.admins`. El asesor no lo reconoce y lo marcó mal. Probado: una cuenta normal recibe `NO_AUTORIZADO`. La migración `20261208110000_admin_solo_duena.sql` agrega una segunda comprobación con `soy_admin()`; es redundante pero inofensiva.
- PENDIENTE (tú): activar "Protección contra contraseñas filtradas" en Supabase → Authentication → Sign In / Providers → Password. Es un interruptor del panel; yo no puedo cambiarlo.
- REVISADO, sin cambios: las tablas privadas sin política (`pagos`, `costos`, `config_negocio`, etc.) están cerradas para todos, que es lo esperado. Las funciones públicas (`tienda_publica`, `crear_pedido`, registros anónimos de visitas y errores) están abiertas a propósito; `registrar_*` anónimas podrían recibir spam de registros, a revisar más adelante.

## Seguridad de sesiones (sección 30)
- HECHO: cada dispositivo que entra queda en la lista (`accesos.html`, desde Mi cuenta → "Dispositivos y accesos"). Migración `20261208100000_accesos_dispositivos.sql` aplicada (tabla `accesos_dispositivos` + función `registrar_acceso`, solo usuarios con sesión; cada cuenta ve solo lo suyo). La etiqueta es general ("Android · Chrome"): dos Chrome del mismo sistema se cuentan como uno.
- HECHO: cerrar sesión en otros dispositivos (ya existía; ahora también desde `accesos.html`).
- Falta: verificación de correo y recuperación de contraseña dependen de conectar Brevo (lo haces tú en Supabase). Falta también la protección de cuenta (límite de intentos de entrada) y avisos de entrada desde un dispositivo nuevo.
- Falta probar en vivo: entrar desde dos equipos y revisar que aparezcan en la lista.

## Última tanda (configuración, actividad)
- 28 Configuración general: HECHO. `configuracion.html` edita nombre, descripción, WhatsApp, correo, dirección, horario, métodos de pago y entrega, categorías (agregar y renombrar), políticas de cambios y devoluciones, y muestra el enlace público. Moneda: solo lectura (USD). Logo y portada: HECHO (subir, cambiar y quitar). Falta: borrar categorías; preferencias de notificaciones.
- 21 Actividad y registro (parte de roles): HECHO. Tabla `auditoria` con disparadores en pedidos, productos, caja, gastos, mercadería, devoluciones, promociones, cuentas, abonos y entregas. Guarda quién, cuándo y qué cambió. `actividad.html` lo muestra con filtros. Solo la dueña lo ve.
- 21 Roles y empleadas: NO HECHO. Para que cada vendedora entre con su propio usuario hay que cambiar las reglas de acceso de todas las tablas. Es un cambio de seguridad grande y necesita aprobación antes de construirse.
- 27 Copias de seguridad: depende del plan de Supabase; revisar en la cuenta. Recuperación de información: no hecho.
- Publicar: los cambios de esta tanda están en la carpeta del proyecto, pero la web en línea no cambia hasta publicarlos.

## Avance de la tanda 19 a 29 (última revisión)
- 19 Promociones: HECHO (incluye cupón en el carrito y aviso de promociones en la tienda). Sin probar con ventas reales.
- 20 Proveedores: HECHO en lo principal. Tabla `proveedores` (ficha con teléfono, dirección y observaciones) y `proveedores.html` con compras totales, deuda pendiente y productos, unido a las compras por nombre. Falta: editar o borrar fichas, y elegir proveedor desde la lista en Mercadería (hoy es texto libre).
- 22 Notificaciones: HECHO en lo principal. Función `notificaciones` y pantalla `notificaciones.html` (enlace "Avisos" en Mi cuenta). Falta: aviso en el panel de Inicio y en el celular (requiere un servicio de notificaciones).
- 24 Reportes: HECHO en lo principal. `reportes.html` con ventas por día, más y menos vendidos, más rentables, clientas frecuentes, cancelados y cuentas pendientes. Descarga en CSV (se abre en Excel); PDF por "Imprimir". Falta: exportar Excel nativo (.xlsx) y gráficos por mes o año.
- 25 Códigos de barras: HECHO para productos. Columna `codigo_barras` única por tienda; `codigos.html` busca con lector o teclado, suma stock y asigna códigos. Código por variante (talla o color): HECHO en pantalla y base; falta probarlo con lector real.
- 21 Roles y empleadas: PENDIENTE. Requiere diseñar usuarios por vendedora y permisos antes de construir (cambia la seguridad de toda la app).
- 23 WhatsApp: PARCIAL. Falta enviar la foto y el precio del producto en el mensaje compartido.
- 26 Experiencia de clientas: PARCIAL. Falta productos vistos y favoritos guardados en la cuenta.
- 27 Copias de seguridad: PENDIENTE de revisar en el plan de Supabase (copias automáticas y recuperación).
- 28 Configuración general: PENDIENTE. Pantalla privada para nombre, logotipo, contacto, moneda, categorías, métodos de pago y políticas.

## Secciones 19 a 29 del documento maestro (estado real)
- 19 Promociones y descuentos: HECHO EN LO PRINCIPAL, sin probar con datos reales. Migración `promociones` aplicada y guardada. Tipos: porcentaje, monto fijo por unidad y precio especial. Se aplican por producto o a todos, con cantidad mínima, fechas de inicio y fin, y cupón opcional. El servidor (crear_pedido) elige la promoción que deja el precio más bajo; cada línea del pedido guarda precio normal y nombre de la promoción. Cupón inválido responde CUPON_INVALIDO. Pantalla `promociones.html` (crear, pausar, activar) con enlace en Mi cuenta. El catálogo muestra precio normal y promocional por producto (solo promociones sin cupón y de 1 unidad).
  - Falta: el catálogo no muestra el cupón ni la lista de promociones activas; el cupón aún no se puede escribir en el carrito de la tienda (crear_pedido ya lo acepta, falta el campo); límite de usos por cupón; promociones combinadas con ofertas de producto (hoy gana la más barata); probar todo con ventas reales.
- 20 Proveedores: PARCIAL. Hoy el proveedor es texto libre en mercadería. Falta la tabla de proveedores con teléfono, dirección, historial y saldo por pagar.
- 21 Roles y empleadas: NO EMPEZADO. Requiere usuarios por vendedora, permisos por rol y auditoría de quién hizo cada venta, compra, gasto o ajuste. Cambia el modelo de seguridad; hay que diseñarlo antes de construir.
- 22 Notificaciones en el panel: NO EMPEZADO.
- 23 WhatsApp y compartir productos: PARCIAL. Ya existe compartir tienda y producto. Falta compartir con foto, precio y enlace directo, y enviar datos de pedidos a clientas.
- 24 Reportes, gráficos, PDF y Excel: PARCIAL. Existen cierres mensual y anual. Faltan gráficos, reportes de productos más/menos vendidos y clientas frecuentes, y exportar PDF y Excel.
- 25 Códigos de barras: NO EMPEZADO.
- 26 Experiencia de clientas: PARCIAL. Favoritos (solo en el celular), buscar, categorías y disponibilidad existen. Faltan productos vistos, consultar promociones y favoritos guardados en la cuenta.
- 27 Copias de seguridad y protección: PARCIAL. Cada tienda solo ve lo suyo (RLS) y existe cerrar sesión en otros celulares. Faltan historial de cambios completo y protección contra eliminación accidental. Las copias automáticas dependen del plan de Supabase: revisar.
- 28 Configuración general privada: NO EMPEZADO. Falta la pantalla de configuración (moneda, métodos de pago, categorías, políticas, preferencias de notificaciones).
- 29 Reglas contables: HECHO en la parte de utilidad. La utilidad estimada ya no resta las compras; resta el costo de lo vendido, las devoluciones reembolsadas y los gastos (migración `utilidad_costo_vendido`). Los abonos no cuentan como utilidad. Falta mostrar el valor del inventario y una sección de cuentas por pagar.
- Nota: el costo de lo vendido usa el promedio de todas las compras registradas, no un costo por cada lote; las devoluciones buenas no devuelven su costo a la utilidad (aproximación).

## Ganancias por producto (sección 17; hecho en base y pantalla, sin probar con datos reales)
- Método: costo promedio ponderado = costo total de todas las compras registradas del producto / unidades compradas. Se decidió así por ser simple de explicar; no se marca costo por unidad.
- Base: migración `ganancias_por_producto` aplicada y guardada en supabase/migrations/. Función ganancias_por_producto(desde, hasta): cuenta pedidos pagados o entregados con fecha de pago en el rango (hora Guayaquil). Sin sesión responde SIN_TIENDA (verificado).
- Pantalla `ganancias.html`: rango rápido (este mes, mes anterior, este año) o fechas a mano, resumen (ventas, costo, ganancia, margen) y lista por producto. Enlace en Mi cuenta.
- Falta: devoluciones y ajustes manuales de stock no cambian el cálculo; productos sin compra registrada salen como "sin costo"; probar con ventas reales.

## Catálogo público (casi todo ya estaba; agregado favoritos y compartir)
- Ya existía en `tienda-demo.html` (enlace /t/tienda): buscar, categorías, tallas o colores, cantidades, disponibilidad, carrito, pedido por WhatsApp y producto pendiente oculto (la base solo entrega productos activos).
- Agregado: botón de corazón en cada producto, chip "Favoritos" (se guarda en el celular de la clienta) y botón Compartir en el detalle del producto.
- Falta: favoritos guardados en la cuenta de la clienta (hoy solo en su celular); compartir un producto con su propio enlace (hoy comparte el enlace de la tienda); probar en celular real.

## Cierres mensual y anual (hecho en base y pantalla, sin probar con datos reales)
- Base: migración `cierres_mensual_anual` aplicada (funciones calcular_cierre_mensual y calcular_cierre_anual). Se calculan desde pedidos y caja_movimientos, no desde los cierres diarios sumados, así no hay duplicados.
- Reglas: saldo inicial del mes = saldo final del último cierre diario anterior al mes (0 si no hay). Ventas cobradas = pedidos pagados en el mes. Total de ventas = pedidos creados en el mes sin cancelados. Cuentas pendientes = pedidos del mes aún solicitados o confirmados. Utilidad estimada = cobrado + ingresos adicionales − compras − gastos − egresos adicionales.
- Pantalla `cierres.html` con pestañas mensual y anual, tabla de 12 meses, y enlace en Mi cuenta.
- Aviso: la base de Supabase no tiene ninguna tienda ni pedido todavía, así que no pude probar los cálculos con datos reales.

## Inventario y clientes (hecho en pantallas, sin probar con datos reales)
- `inventario.html`: stock por producto, filtro (pocas, agotados, sin control), cambiar stock a mano. Usa la columna stock de productos; no necesita base nueva.
- `clientes.html`: clientas con pedidos pagados o entregados, agrupadas por teléfono (o nombre). Sale de la tabla de pedidos; no necesita base nueva.
- Ojo: los pedidos viejos anonimizados (legal de privacidad) quedan como "Cliente" y se juntan en una sola fila.
- Enlaces: Caja diaria, Inventario y Clientes ya aparecen en "Mi cuenta" de app-vendedor.html.
- Falta: ficha de cada clienta con historial; compras de mercancía que suman stock.

## Cuentas con contraseña (hecho en código, sin probar en vivo)
- Hecho: entrar con correo + contraseña, crear cuenta (nombre, correo, contraseña, repetir, nombre de tienda), "¿Olvidaste tu contraseña?", pantalla para escribir la contraseña nueva, y "Cerrar sesión en otros celulares" en Mi cuenta. Archivos: entrar.html, vl-datos.js, app-vendedor.html.
- Sigue entrando el enlace al correo ("Entrar con enlace al correo").
- BLOQUEADO hasta conectar Brevo (SMTP): los correos de confirmar cuenta y de recuperar contraseña solo llegan a la dueña del proyecto. Las demás personas no los reciben.
- No hecho: lista de sesiones activas, registro de inicios de sesión (requieren cambios en la base).
- Pendiente de decidir: el PDF "Proyecto_maestro_desarrollo_aplicacion.pdf" no se pudo leer. Falta inventario, compras, gastos, contabilidad y cierres (sección del PDF).

## Hotmart
- Webhook pendiente de probar con una compra o un evento de prueba.
- Revisar en Supabase la tabla de eventos de Hotmart y los registros de la función hotmart-webhook.

## Pendientes generales
- Probar la app en un celular real.
- Revisión legal de términos y privacidad antes de cobrar.
