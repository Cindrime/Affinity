import {bonus_orario_5a as base} from './cataloghi_lotti_5a.js';

const chiave = 'bonus-orario:v1';
const istante = s => typeof s === 'string' && /^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ$/.test(s) &&
  Number.isFinite(Date.parse(s)) && new Date(s).toISOString().replace('.000Z','Z') === s;
const valida = c => c?.version === 1 && istante(c.inizio) && istante(c.fine) &&
  c.inizio < c.fine && [2,3].includes(c.moltiplicatore);

export function fattore(c, ora) {
  return c?.attivo === true && valida(c) && ora >= Date.parse(c.inizio) && ora < Date.parse(c.fine)
    ? c.moltiplicatore : 1;
}

export async function bonusOrario(tx, ora) {
  return fattore(await tx.get(chiave), ora);
}

export async function adminBonus(req, st, token) {
  const url = new URL(req.url);
  if (!token || url.searchParams.get('k') !== token) return new Response(null,{status:403});
  const headers = {'cache-control':'no-store','referrer-policy':'no-referrer'};
  if (req.method === 'GET') {
    const {version,inizio,fine,moltiplicatore,attivo} = {...base,...await st.get(chiave)};
    const dati = JSON.stringify({version,inizio,fine,moltiplicatore},null,2).replaceAll('<','\\u003c');
    return new Response(`<!doctype html><html lang="it"><meta charset="utf-8"><title>Bonus monete</title>
      <h1>Bonus monete a orario</h1><p>Impostazioni › Interruttori — ${attivo === true ? 'acceso' : 'spento'}</p>
      <p>Orari UTC, per esempio "2026-12-19T00:00:00Z". Inizio incluso, fine esclusa.
      Moltiplicatore 2 o 3. Vale il bonus più alto. I tetti giornalieri restano invariati.</p>
      <form method="post"><textarea name="regole" rows="9" cols="46">${dati}</textarea><button>Salva</button></form></html>`,
      {headers:{...headers,'content-type':'text/html; charset=utf-8'}});
  }
  if (req.method !== 'POST') return new Response(null,{status:405});
  if (req.headers.get('origin') !== url.origin) return new Response(null,{status:403});
  let c;
  try { c = JSON.parse((await req.formData()).get('regole')); }
  catch { return new Response(null,{status:400}); }
  if (!valida(c) || Object.keys(c).length !== 4) return new Response('Controlla orari UTC e moltiplicatore.',{status:400});
  await st.transaction(async tx => {
    const prima = await tx.get(chiave);
    await tx.put(chiave,{...c,attivo:prima?.attivo === true});
  });
  return Response.redirect(url.href,303);
}
