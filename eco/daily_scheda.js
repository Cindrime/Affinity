import {erroreRotta} from './errore_rotta.js';
import {testi} from "./daily_scheda_lingue.js";

export const limite = 240;
export function scheda({lingua, id, risolta, indizi, giorno}, origine="https://cindrime.eu") {
  if (giorno !== undefined) {
    if (typeof giorno !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(giorno)) return null;
    const data = new Date(giorno + "T00:00:00Z");
    if (!Number.isFinite(data.getTime()) || data.toISOString().slice(0,10) !== giorno) return null;
  }
  const l = lingua==="pt" ? "pt-BR" : lingua;
  if (!Object.hasOwn(testi,l) || typeof id!=="string" || !/^[\w-][\w.-]{0,79}$/.test(id) ||
      typeof risolta!=="boolean" || !Number.isInteger(indizi) || indizi<1 || indizi>5) return null;
  const [si,no,uno,molti,invito,locale] = testi[l];
  const griglia = "🟪".repeat(indizi-1)+(risolta?"🟩":"🟥")+"⬛".repeat(5-indizi);
  const titolo = "Allusive · Daily";
  const risultato = (risolta?si:no)+" · "+indizi+" "+(indizi===1?uno:molti);
  const url = origine+"/daily/scheda/"+l+"/"+id+"/"+Number(risolta)+"/"+indizi+(giorno ? "?giorno="+giorno : "");
  const testo = [titolo,griglia,risultato,url].join("\n");
  if (testo.length>limite) return null;
  // Un Daily approvato non fa parte degli enigmi ordinari esposti da /e/.
  const sfida = "/gioco/?daily="+id+"&l="+l.slice(0,2)+(giorno ? "&giorno="+giorno : "");
  return {titolo,griglia,risultato,url,testo,invito,locale,lingua:l,sfida};
}

export function paginaDaily(req) {
  if (!["GET","HEAD"].includes(req.method)) return erroreRotta(405, {Allow:"GET, HEAD"}, req);
  const u=new URL(req.url);
  const match=/^\/daily\/scheda\/([a-zA-Z-]+)\/([\w.-]+)\/([01])\/([1-5])$/.exec(u.pathname);
  const giorni=u.searchParams.getAll("giorno");
  const s=match && giorni.length<=1 && scheda({giorno:giorni[0],lingua:match[1],id:match[2],risolta:match[3]==="1",indizi:+match[4]},u.origin);
  if (!s) return erroreRotta(404, {}, req);
  const {lingua,titolo,griglia,risultato,url,locale,sfida,invito}=s;
  const html=`<!doctype html><html lang="${lingua}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex">
<title>${titolo} · ${risultato}</title><meta property="og:type" content="website">
<meta property="og:title" content="${titolo}"><meta property="og:locale" content="${locale}">
<meta property="og:description" content="${griglia} · ${risultato}">
<meta property="og:url" content="${url}"><meta property="og:image" content="${u.origin}/anteprima-allusive.png">
<meta property="og:image:width" content="1200"><meta property="og:image:height" content="630">
<meta property="og:image:alt" content="Allusive"><meta property="og:image:type" content="image/png">
<meta name="twitter:title" content="${titolo}"><meta name="twitter:description" content="${griglia} · ${risultato}">
<meta name="twitter:image" content="${u.origin}/anteprima-allusive.png"><meta name="twitter:card" content="summary_large_image"><link rel="canonical" href="${url}">
<style>body{display:grid;place-items:center;min-height:100svh;margin:0;background:#09091a;color:#fff;font:1.15rem system-ui;text-align:center}
main{padding:2rem 1rem;border-radius:2rem;background:linear-gradient(#302450,#16132d);width:min(78vw,24rem)}
h1{font:2rem Georgia;color:#ffefc9}strong{font-size:clamp(1.3rem,7vw,2rem)}a{display:inline-block;background:#ffdf9a;color:#17112c;padding:1rem 2rem;border-radius:3rem;text-decoration:none;font-weight:bold}</style>
</head><body><main><h1>${titolo}</h1><strong>${griglia}</strong><p>${risultato}</p><a href="${sfida}">${invito}</a></main></body></html>`;
  return new Response(req.method==="HEAD"?null:html,{headers:{"content-type":"text/html; charset=utf-8","cache-control":"public, max-age=900","referrer-policy":"no-referrer","content-security-policy":"default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'"}});
}
