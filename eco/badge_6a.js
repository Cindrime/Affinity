import datiJson from './badge_6a.json' with {type:'json'};
import {leggiRegola} from './regole_versionate_5a.js';
const dati = leggiRegola('badge_6a', datiJson);
import {salvaRegole} from './registro_regole.js';
import {erroreRotta} from './errore_rotta.js';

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
function presenti(c,n,regali) {
  return new Set([...(c.inviati || []), ...(Array.isArray(n.posseduti) ? n.posseduti : []),
    ...regali.map(r=>r.oggetto)]);
}
function candidati(c,n,regali) {
  const assegnati=presenti(c,n,regali);
  return Object.keys(regole).filter(id=>{
    const [campo,min] = regole[id];
    return !assegnati.has(id) && c[campo] >= min;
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
export async function adminBadge(req, st, token, env) {
  const url = new URL(req.url);
  if (!token || url.searchParams.get('k')!==token) return erroreRotta(403);
  if (req.method==='POST') {
    if (req.headers.get('origin')!==url.origin) return new Response(null,{status:403});
    const form = await req.formData().catch(()=>null);
    if (form?.get('azione')==='assegna') {
      if (form.get('confermo')!=='si') return new Response(null,{status:400});
      if (!await retroAttivo(st)) return new Response(null,{status:403});
      return assegna(st,env);
    }
    const valore = form?.get('attivo');
    if (!['0','1'].includes(valore)) return new Response(null,{status:400});
    await st.transaction(tx=>salvaRegole(tx,config,{version:1,attivo:valore==='1'},'badge',{attivo:false}));
    return Response.redirect(req.url,303);
  }
  if (req.method!=='GET') return erroreRotta(405);
  const totali = Object.fromEntries(Object.keys(regole).map(k=>[k,0]));
  const ora = Date.now();
  let startAfter;
  for (;;) {
    const pagina = await st.list({prefix:'u:', limit:100,...(startAfter ? {start:startAfter+"\0"} : {})});
    for (const [key,u] of pagina) {
      startAfter = key;
      if (u.id.startsWith('bot:')) continue;
      const n = (await st.get('d:'+u.id))?.dati?.nativa || {};
      const c = stato(u,n,await st.get('badge6:'+u.id),ora);
      for (const k of candidati(c,n,await st.get('r:'+u.id)||[])) totali[k]++;
    }
    if (pagina.size<100) break;
  }
  const acceso = await attivo(st);
  if (url.searchParams.has('json')) return Response.json({attivo:acceso,totali});
  const azione = await retroAttivo(st) ? '<form method=post><label><input type=checkbox required name=confermo value=si>Confermo la consegna dei badge mancanti a tutti i giocatori idonei</label><button name=azione value=assegna>Assegna</button></form>' : '';
  return new Response('<meta charset=utf-8><meta name=referrer content=no-referrer><h1>Badge automatici · '+(acceso?'attivi':'spenti')+
    '</h1><form method=post><button name=attivo value="'+Number(!acceso)+'">'+(acceso?'Disattiva':'Attiva')+
    '</button></form><h2>Anteprima senza assegnazione</h2>'+Object.entries(totali).map(([k,v])=>k+' · '+v).join('<br>')+azione,
    {headers:{'content-security-policy':"frame-ancestors 'none'; form-action 'self'",'content-type':'text/html;charset=utf-8','cache-control':'no-store'}});
}

const retroAttivo = async st => (await st.get('cfg:retro-badge:v1'))?.attivo !== false;
async function assegna(st,env) {
  const rac=env.RACCOLTA.get(env.RACCOLTA.idFromName('principale'));
  const registra=azione=>rac.fetch(new Request('https://x/api/aehtra/log-azione',{
    method:'POST',body:JSON.stringify({chi:'Pannello badge',azione})}));
  // Nessuna consegna se non possiamo registrare la richiesta.
  if (!(await registra('Avvio assegnazione retroattiva badge')).ok) return new Response(null,{status:503});
  const ora=Date.now();
  let start, assegnati=0, rinviati=0;
  for (;;) {
    const pagina=await st.list({prefix:'u:',limit:100,...(start?{start}:{})});
    for (const key of pagina.keys()) {
      start=key+'\0';
      const [nuovi,residui]=await st.transaction(async tx=>{
        const u=await tx.get(key);
        if (!u || key!=='u:'+u.id || u.id.startsWith('bot:') || !await retroAttivo(tx)) return [0,0];
        const n=(await tx.get('d:'+u.id))?.dati?.nativa || {};
        const c=stato(u,n,await tx.get('badge6:'+u.id),ora);
        const posta=await tx.get('r:'+u.id) || [];
        const mancanti=candidati(c,n,posta);
        const invii=mancanti.slice(0,Math.max(0,50-posta.length));
        if (invii.length) {
          for (const oggetto of invii) posta.push({id:crypto.randomUUID(),oggetto,
            quando:new Date(ora).toISOString(),monete:0,gettoni:0,scudi:0,messaggio:''});
          c.inviati=[...(c.inviati||[]),...invii];
          await tx.put('r:'+u.id,posta);
          await tx.put('badge6:'+u.id,c);
        }
        return [invii.length,mancanti.length-invii.length];
      });
      assegnati+=nuovi;
      rinviati+=residui;
    }
    if (pagina.size<100) break;
  }
  const r=await registra('Badge assegnati '+assegnati+', rinviati per posta piena '+rinviati);
  return Response.json({assegnati,rinviati,registrato:r.ok},{headers:{'cache-control':'no-store'}});
}

// Una pagina di profili alla volta. Anche i regali in attesa contano come assegnati.
export async function rapportoBadge(st,ora,dopo) {
  if ((await st.get('cfg:rapporto-badge:v1'))?.attivo===false) return new Response(null,{status:404});
  const pagina=await st.list({prefix:'u:',limit:101,...(dopo?{start:'u:'+dopo+'\0'}:{})});
  const differenze=[];
  let ultimo, esaminati=0;
  for (const [key,u] of [...pagina].slice(0,100)) {
    ultimo=key.slice(2);
    if (!u?.id || u.id.startsWith('bot:')) continue;
    esaminati++;
    const id=u.id;
    const dati=await st.get(['d:'+id,'badge6:'+id,'r:'+id]);
    const n=dati.get('d:'+id)?.dati?.nativa || {};
    const c=stato(u,n,dati.get('badge6:'+id),ora);
    const regali=dati.get('r:'+id)||[];
    const mancanti=candidati(c,n,regali);
    const senzaRequisiti=[...presenti(c,n,regali)].filter(k=>{
      if (!Object.hasOwn(regole,k)) return false;
      const [campo,min]=regole[k];
      return !(c[campo]>=min);
    });
    if (mancanti.length || senzaRequisiti.length) differenze.push({id,mancanti,senzaRequisiti});
  }
  return Response.json({version:1,esaminati,differenze,dopo:pagina.size>100?ultimo:null});
}
