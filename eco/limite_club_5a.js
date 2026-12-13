import {limite_club_5a as base} from './cataloghi_lotti_5a.js';

const chiave = 'limite-club:v1';
const valido = n => Number.isSafeInteger(n) && n >= 1 && n <= 30;
const massimo = c => valido(c?.massimo) ? c.massimo : base.massimo;

export async function massimoClub(st) {
  const c = await st.get(chiave) ?? base;
  return c.attivo === true ? massimo(c) : base.massimo;
}

export async function limite_club(st, totale, lingua) {
  const c = await st.get(chiave) ?? base;
  if (c.attivo !== true || totale <= massimo(c)) return null;
  const l = lingua === 'pt' ? 'pt-BR' : lingua;
  const testo = Object.hasOwn(base.testi,l) ? base.testi[l] : base.testi.it;
  return testo.replace('{n}',String(massimo(c)));
}

export async function pannello_club(req,st,token) {
  const u = new URL(req.url);
  if (!token || u.searchParams.get('k') !== token) return new Response(null,{status:403});
  if (req.method === 'POST') {
    if (req.headers.get('origin') !== u.origin) return new Response(null,{status:403});
    const dati = await req.formData().catch(()=>null);
    const n = Number(dati?.get('massimo'));
    if (!valido(n)) return new Response(null,{status:400});
    await st.transaction(async tx=>{
      const prima = await tx.get(chiave);
      await tx.put(chiave,{version:1,massimo:n,attivo:prima?.attivo===true});
    });
    return Response.redirect(u.href,303);
  }
  if (req.method !== 'GET') return new Response(null,{status:405});
  const c = await st.get(chiave);
  return new Response('<!doctype html><html lang="it"><meta charset="utf-8"><title>Numero massimo di membri del Club</title>'+
    '<h1>Numero massimo di membri del Club</h1><p>Impostazioni › Interruttori — '+(c?.attivo===true?'acceso':'spento')+'</p>'+
    '<form method="post"><label>Limite da 1 a 30 <input required type="number" min="1" max="30" name="massimo" value="'+massimo(c)+'"></label><button>Salva</button></form></html>',
    {headers:{'content-type':'text/html; charset=utf-8','cache-control':'no-store','referrer-policy':'no-referrer'}});
}
