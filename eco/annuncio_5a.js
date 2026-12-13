import {annuncio_5a as base} from './cataloghi_lotti_5a.js';
import {romaGiorno} from './temi_feste.js';

export const chiaveAnnuncio = 'annuncio:v1';
const lingue = ['it','en','es','fr','de','pt-BR'];
const data = s => typeof s === 'string' && /^\d{4}-\d\d-\d\d$/.test(s) &&
  Number.isFinite(Date.parse(s)) && new Date(s).toISOString().startsWith(s);
const valido = c => c?.version === 1 && data(c.dal) && data(c.al) && c.dal <= c.al &&
  lingue.every(l => {
    const s = c.testi?.[l];
    return typeof s === 'string' && s.trim() && s.length <= 140 && !/[<>\x00-\x1f]/.test(s);
  });
const escape = s => String(s ?? '').replaceAll('&','&amp;').replaceAll('"','&quot;').replaceAll('<','&lt;').replaceAll('>','&gt;');
const headers = {'cache-control':'no-store', 'referrer-policy':'no-referrer'};

export async function annuncio(req, st, token, ora) {
  const url = new URL(req.url);
  if (url.pathname === '/api/annuncio') {
    if (req.method !== 'GET') return new Response(null,{status:405});
    const c = await st.get(chiaveAnnuncio);
    const oggi = romaGiorno(new Date(ora));
    const visibile = c?.attivo === true && valido(c) && c.dal <= oggi && oggi <= c.al;
    return Response.json({annuncio:visibile ? {testi:Object.fromEntries(lingue.map(l => [l,c.testi[l]])), dal:c.dal, al:c.al} : null},{headers});
  }
  if (!token || url.searchParams.get('k') !== token) return new Response(null,{status:403});
  if (req.method === 'POST') {
    if (req.headers.get('origin') !== url.origin) return new Response(null,{status:403});
    const f = await req.formData().catch(() => null);
    if (!f) return new Response(null,{status:400});
    const testi = Object.fromEntries(lingue.map(l => [l,String(f.get(l) ?? '').trim()]));
    const bozza = {version:1, dal:f.get('dal'), al:f.get('al'), testi};
    if (!valido(bozza)) return new Response('Controlla le date e i sei testi.',{status:400});
    await st.transaction(async tx => {
      const prima = await tx.get(chiaveAnnuncio);
      await tx.put(chiaveAnnuncio,{...bozza,attivo:prima?.attivo === true});
    });
    return Response.redirect(url.href,303);
  }
  if (req.method !== 'GET') return new Response(null,{status:405});
  const c = {...base,...await st.get(chiaveAnnuncio)};
  const campo = (nome,tipo,v) => '<p><label>'+nome+' <input required type="'+tipo+'" name="'+nome+'" maxlength="140" value="'+escape(v)+'"></label></p>';
  return new Response('<!doctype html><html lang="it"><meta charset="utf-8"><title>Annuncio del giorno</title>'+
    '<h1>Annuncio del giorno</h1><p>Stato in Impostazioni › Interruttori — '+(c.attivo === true ? 'acceso' : 'spento')+
    '</p><p>Date incluse, ora di Roma. Massimo 140 caratteri per lingua.</p><form method="post">'+
    campo('dal','date',c.dal)+campo('al','date',c.al)+lingue.map(l => campo(l,'text',c.testi?.[l])).join('')+
    '<button>Salva</button></form></html>',{headers:{...headers,'content-type':'text/html; charset=utf-8'}});
}
