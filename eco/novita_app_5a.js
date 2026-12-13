import {novita_app_5a as base} from './cataloghi_lotti_5a.js';

// Il catalogo è ordinato dalla novità più recente.
export async function novitaApp(req,st) {
  if (req.method !== 'GET') return new Response(null,{status:405});
  const versione = new URL(req.url).searchParams.get('versione');
  const stato = await st.get('novita-app:v1') ?? base;
  const novita = stato.attivo === true && base.version === 1
    ? base.novita.filter(n => versione === null || n.versione === versione).slice(0,5)
    : [];
  return Response.json({novita},{headers:{'cache-control':'no-store'}});
}
