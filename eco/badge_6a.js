import datiJson from './badge_6a.json' with {type:'json'};
import {leggiRegola} from './regole_versionate_5a.js';
const dati = leggiRegola('badge_6a', datiJson);

const regole = {...dati.speciali};
for (const [tema, [campo, ...valori]] of Object.entries(dati.temi))
  dati.livelli.forEach((grado,i) => regole['badge_'+tema+'_'+grado] = [campo,valori[i]]);

const config = 'config:badge6';
const attivo = async st => (await st.get(config))?.attivo === true;
function stato(u, n, prima, ora) {
  const c = {...prima, version:1, primoAccesso:1};
  const data = new Date(u.creato);
  data.setUTCFullYear(data.getUTCFullYear()+1);
  c.anniversario = Number(ora >= +data);
  c.serie = Math.max(c.serie || 0, Number.isSafeInteger(n.record) ? n.record : 0);
  return c;
}
function candidati(c,n,regali) {
  const presenti = new Set([...(c.inviati || []), ...(Array.isArray(n.posseduti) ? n.posseduti : []),
    ...regali.map(r=>r.oggetto)]);
  return Object.keys(regole).filter(id=>{
    const [campo,min] = regole[id];
    return !presenti.has(id) && c[campo] >= min;
  });
}

// Usare nella stessa transazione dell'esito. Una chiave per evento evita doppi accrediti.
export async function conta(tx,id,evento='',incrementi={},ora=Date.now()) {
  if (!id || id.startsWith('bot:')) return;
  const key = 'badge6:'+id, marker = key+':'+evento;
  if (evento && await tx.get(marker)) return;
  const u = await tx.get('u:'+id);
  if (!u) return;
  const n = (await tx.get('d:'+id))?.dati?.nativa || {};
  const prima = await tx.get(key) || {};
  const c = stato(u,n,prima,ora);
  for (const [k,v] of Object.entries(incrementi)) c[k]=(c[k]||0)+Number(v);
  if (evento) await tx.put(marker,true);
  if (await attivo(tx)) {
    const lista = await tx.get('r:'+id) || [];
    const pronti = candidati(c,n,lista).filter(k=>prima.attesa?.includes(k) || !((prima[regole[k][0]] || 0) >= regole[k][1]));
    const nuovi = pronti.slice(0,Math.max(0,50-lista.length));
    c.attesa = pronti.slice(nuovi.length);
    for (const oggetto of nuovi) {
      lista.push({id:crypto.randomUUID(),oggetto,quando:new Date(ora).toISOString(),
        monete:0,gettoni:0,scudi:0,messaggio:''});
    }
    if (nuovi.length) {
      c.inviati = [...(c.inviati||[]), ...nuovi];
      await tx.put('r:'+id,lista);
    }
  }
  await tx.put(key,c);
}
export function piazzamento(posizione) {
  return {podi:posizione>=1 && posizione<=3, torneiVinti:posizione===1};
}
export async function adminBadge(req, st, token) {
  const url = new URL(req.url);
  if (!token || url.searchParams.get('k')!==token) return new Response(null,{status:403});
  if (req.method==='POST') {
    if (req.headers.get('origin')!==url.origin) return new Response(null,{status:403});
    const valore = (await req.formData()).get('attivo');
    if (!['0','1'].includes(valore)) return new Response(null,{status:400});
    await st.put(config,{version:1,attivo:valore==='1'});
    return Response.redirect(req.url,303);
  }
  if (req.method!=='GET') return new Response(null,{status:405});
  const totali = Object.fromEntries(Object.keys(regole).map(k=>[k,0]));
  const ora = Date.now();
  let startAfter;
  for (;;) {
    const pagina = await st.list({prefix:'u:', limit:100,...(startAfter ? {start:startAfter+"\0"} : {})});
    for (const [key,u] of pagina) {
      startAfter = key;
      const n = (await st.get('d:'+u.id))?.dati?.nativa || {};
      const c = stato(u,n,await st.get('badge6:'+u.id),ora);
      for (const k of candidati(c,n,await st.get('r:'+u.id)||[])) totali[k]++;
    }
    if (pagina.size<100) break;
  }
  const acceso = await attivo(st);
  if (url.searchParams.has('json')) return Response.json({attivo:acceso,totali});
  return new Response('<meta charset=utf-8><meta name=referrer content=no-referrer><h1>Badge automatici · '+(acceso?'attivi':'spenti')+
    '</h1><form method=post><button name=attivo value="'+Number(!acceso)+'">'+(acceso?'Disattiva':'Attiva')+
    '</button></form><h2>Anteprima senza assegnazione</h2>'+Object.entries(totali).map(([k,v])=>k+' · '+v).join('<br>'),
    {headers:{'content-type':'text/html;charset=utf-8','cache-control':'no-store'}});
}
