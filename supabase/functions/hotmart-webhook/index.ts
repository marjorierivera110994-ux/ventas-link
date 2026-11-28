// Ventas Link · hotmart-webhook — recibe los avisos automáticos de Hotmart (pago aprobado, reembolso, contracargo).
// Seguridad: solo acepta el aviso si trae la clave HOTTOK correcta (cabecera X-Hotmart-Hottok).
// La clave vive en los secretos de Supabase (HOTTOK_SECRET), nunca en el código ni en el navegador.
import { createClient } from 'npm:@supabase/supabase-js@2.119.0';

// Qué oferta de Hotmart es cada plan. Los códigos salen de los links de pago (?off=...).
const OFERTAS: Record<string, number> = {
  'pp89sn7g': 31,   // mensual: $4.99 → 31 días
  'n06wlzaw': 365,  // anual: $59.88 → 365 días
};
const APROBADOS = ['PURCHASE_APPROVED', 'PURCHASE_COMPLETE'];
const DEVUELTOS = ['PURCHASE_REFUNDED', 'PURCHASE_CHARGEBACK'];

function igual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
}

Deno.serve(async (req: Request) => {
  if (req.method !== 'POST') return new Response('metodo_no_permitido', { status: 405 });

  const url = Deno.env.get('SUPABASE_URL');
  const secreta = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  const hottok = Deno.env.get('HOTTOK_SECRET');
  if (!url || !secreta || !hottok) return new Response('configuracion', { status: 500 });

  // 1) ¿El aviso viene de Hotmart? Si la clave no coincide, se rechaza sin procesar nada.
  const recibido = req.headers.get('x-hotmart-hottok') ?? '';
  if (!igual(recibido, hottok)) return new Response('no_autorizado', { status: 401 });

  let aviso: any;
  try { aviso = await req.json(); } catch { return new Response('pedido_invalido', { status: 400 }); }

  const evento = String(aviso?.event ?? '');
  const datos = aviso?.data ?? {};
  const transaccion = String(datos?.purchase?.transaction ?? '');
  const correo = String(datos?.buyer?.email ?? '').trim().toLowerCase();
  const oferta = String(datos?.purchase?.offer?.code ?? '');

  // Eventos que no nos importan: se confirman para que Hotmart no los reenvíe.
  const accion = APROBADOS.includes(evento) ? 'activar' : DEVUELTOS.includes(evento) ? 'quitar' : null;
  if (!accion || !transaccion || !correo) return new Response(JSON.stringify({ ok: true, ignorado: evento }), { status: 200 });

  const dias = accion === 'activar' ? OFERTAS[oferta] : 0;
  if (accion === 'activar' && !dias) {
    // Oferta que no reconocemos: no damos plan a ciegas. Queda registrado para revisarlo.
    console.error('oferta_desconocida', oferta, transaccion);
    return new Response(JSON.stringify({ ok: false, error: 'OFERTA_DESCONOCIDA' }), { status: 200 });
  }

  // 2) Aplicar el pago en la base (con la clave de servicio, solo aquí en el servidor).
  const admin = createClient(url, secreta, { auth: { persistSession: false, autoRefreshToken: false } });
  const { data, error } = await admin.rpc('hotmart_aplicar', {
    p_transaccion: transaccion, p_evento: evento, p_correo: correo, p_accion: accion, p_dias: dias,
  });
  if (error) {
    console.error('hotmart_aplicar', error.message);
    return new Response('error_interno', { status: 500 }); // Hotmart lo reintenta después
  }
  return new Response(JSON.stringify({ ok: true, resultado: data }), { status: 200, headers: { 'Content-Type': 'application/json' } });
});
