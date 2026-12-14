import { SEZIONI, elenco } from './interruttori.js';

const testo = valore => String(valore).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');

function stato(voce) {
  if (voce.nonLetto) return 'Non disponibile';
  if (voce.inArrivo) return 'In arrivo';
  return voce.acceso ? 'Acceso' : 'Spento';
}

// Chiamata solo dopo il controllo della chiave del pannello web.
export async function sezioneAdmin(id, env, ut, token) {
  const sezione = SEZIONI.find(s => s.id === id);
  if (!sezione) return new Response('Sezione sconosciuta', {status:404});
  const rac = env.RACCOLTA.get(env.RACCOLTA.idFromName('principale'));
  const aspetto = env.ASPETTO.get(env.ASPETTO.idFromName('aspetto'));
  const leggi = stub => path => stub.fetch(new Request('https://x'+path, {headers:{'x-admin':token}}));
  const {voci} = await elenco(env, {
    utenti: leggi(ut), raccolta: leggi(rac),
    aspetto: path => aspetto.fetch(new Request('https://x'+path))
  });
  const righe = voci.filter(v => v.sezione === id).map(v =>
    `<tr><th scope="row">${testo(v.nome)}<br><code>${testo(v.id)}</code></th>
    <td>${stato(v)}</td><td>${testo(v.cosa)}</td></tr>`).join('');
  return new Response(`<!doctype html><html lang="it"><meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>${testo(sezione.nome)} · Allusive</title>
    <style>body{font:1rem/1.5 system-ui;margin:2rem auto;max-width:60rem;padding:0 1rem}
    table{border-collapse:collapse}th,td{padding:.6rem;border-bottom:1px solid #aaa;text-align:left;vertical-align:top;overflow-wrap:anywhere}code{font-weight:normal;font-size:.8em}</style>
    <h1>${testo(sezione.nome)}</h1><p>${testo(sezione.nota)}</p>
    <p>Sola lettura. Per modificare una voce, cerca il codice in Impostazioni → Interruttori nell’app.</p>
    <table><thead><tr><th>Voce</th><th>Stato</th><th>Effetto</th></tr></thead><tbody>${righe}</tbody></table></html>`,
    {headers:{'content-type':'text/html; charset=utf-8','cache-control':'private, no-store',
      'referrer-policy':'no-referrer','content-security-policy':"default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'"}});
}
