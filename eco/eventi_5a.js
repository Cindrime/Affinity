import {lettura,invalida} from './cache_pubblica.js';
import {salvaRegole} from './registro_regole.js';
import {erroreRotta} from './errore_rotta.js';
import {baseEventi as base} from './basi_interruttori_5a.js';
import {FESTE,romaGiorno} from "./temi_feste.js";
import {TETTO_GUADAGNI_GIORNO,TETTO_MONETE_PARTITE_GIORNO} from "./config.js";

const key="eventi:v1";
const lingue=["it","en","es","fr","de","pt-BR"];
const temi=FESTE.map(f=>f.id);
const modi=["Daily","Solo","Party","Detective"];
const data=s=>/^\d{4}-\d\d-\d\d$/.test(s) && Number.isFinite(Date.parse(s)) && new Date(s).toISOString().startsWith(s);
const limite=Math.min(TETTO_GUADAGNI_GIORNO,TETTO_MONETE_PARTITE_GIORNO);
const visibili=(c,g)=>c.attivo?c.eventi.filter(e=>e.attivo && e.dal<=g && g<=e.al):[];

export function aggiorna(c,f) {
  const azione=f.get("azione"), id=f.get("id");
  if (azione==="calendario") return {...c,attivo:f.get("attivo")==="1"};
  if (azione==="stato" && c.eventi.some(e=>e.id===id))
    return {...c,eventi:c.eventi.map(e=>e.id===id?{...e,attivo:f.get("attivo")==="1"}:e)};
  const nome=Object.fromEntries(lingue.map(l=>[l,String(f.get(l)||"").trim()]));
  const descrizione={};
  for (const lingua of lingue) {
    const testo=f.get("descrizione-"+lingua);
    if (testo===null) continue;
    if (typeof testo!=="string" || testo.length>500 || /[<>\x00-\x1F]/.test(testo)) return null;
    if (testo.trim()) descrizione[lingua]=testo.trim();
  }
  const dal=f.get("dal"), al=f.get("al"), premio=Number(f.get("premio"));
  const tema=f.get("tema"),modalita=f.get("modalita");
  if (azione!=="crea" || !id || !/^[a-z0-9-]{1,40}$/.test(id) || c.eventi.some(e=>e.id===id) ||
      c.eventi.length>=50 || !data(dal) || !data(al) || dal>al || !temi.includes(tema) || !modi.includes(modalita) ||
      !Number.isInteger(premio) || premio<1 || premio>limite ||
      Object.values(nome).some(s=>!s || s.length>60 || /[<>\x00-\x1F]/.test(s))) return null;
  return {...c,eventi:[...c.eventi,{id,nome,...(Object.keys(descrizione).length?{descrizione}:{}),dal,al,premio,tema,modalita,attivo:false}]};
}

function pannello(c,g) {
  const toggle=(azione,attivo,id="")=>`<form method="post"><input type="hidden" name="azione" value="${azione}"><input type="hidden" name="id" value="${id}"><button name="attivo" value="${attivo?0:1}">${attivo?"Disattiva":"Attiva"} ${id||"calendario"}</button></form>`;
  const campo=(k,t="text")=>`<label>${k} <input required name="${k}" type="${t}" maxlength="60"></label>`;
  const lista=(k,v)=>`<label>${k} <select name="${k}">${v.map(x=>"<option>"+x+"</option>").join("")}</select></label>`;
  const scheda=e=>`<article><b>${e.nome.it}</b> · ${e.dal} → ${e.al} · ${e.tema} · ${e.modalita} · Premio simbolico ${e.premio}</article>`;
  return `<!doctype html><html lang="it"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Eventi Allusive</title>
  <style>body{background:#12102b;color:#faf6ff;font:17px system-ui;margin:auto;max-width:760px;padding:24px}button,input,select{font:inherit;margin:6px;padding:8px}button{background:#ffe5ac;border:0;border-radius:8px}article{padding:14px;background:#282352}label{display:block}</style>
  <h1>Calendario eventi</h1>${toggle("calendario",c.attivo)}
  <h2>Cosa vedrà il giocatore · ${g} (Roma)</h2>${visibili(c,g).map(scheda).join("")||"Nessun evento visibile."}
  <h2>Programma</h2>${c.eventi.map(e=>scheda(e)+toggle("stato",e.attivo,e.id)).join("")}
  <h2>Nuova bozza</h2><p>Usa un codice univoco con lettere minuscole, numeri e trattini. Date incluse. Il premio è indicativo, senza accrediti.</p>
  <form method="post"><input type="hidden" name="azione" value="crea">${["id",...lingue].map(x=>campo(x)).join("")}
  <fieldset><legend>Descrizioni facoltative (massimo 500 caratteri)</legend>
  ${lingue.map(l=>`<label>${l} <input name="descrizione-${l}" maxlength="500"></label>`).join("")}</fieldset>
  ${campo("dal","date")}${campo("al","date")}${lista("tema",temi)}${lista("modalita",modi)}
  <label>Premio <input required type="number" min="1" max="${limite}" name="premio" value="1"></label><button>Crea bozza</button></form></html>`;
}

export async function eventi(req,st,token,ora) {
  const url=new URL(req.url), admin=url.pathname==="/api/admin/eventi";
  if (admin && (!token || url.searchParams.get("k")!==token)) return erroreRotta(403);
  if (admin && req.method==="POST") {
    if (req.headers.get("origin")!==url.origin) return erroreRotta(403);
    const f=await req.formData().catch(()=>null);
    if (!f || !await st.transaction(async tx=>{
      const c=aggiorna(await tx.get(key)||base,f);
      if (!c) return false;
      const stati=x=>({attivo:x.attivo,...Object.fromEntries((x.eventi??[]).map((e,i)=>['evento'+i,e.attivo]))});
      const defaultEventi=Object.fromEntries(c.eventi.map((e,i)=>['evento'+i,false]));
      await salvaRegole(tx,key,c,'calendario',{attivo:false,...defaultEventi},x=>stati(x.eventi?x:base));
      return true;
    })) return erroreRotta(400);
    invalida(st,"eventi");
    return new Response(null,{status:303,headers:{location:req.url,"referrer-policy":"no-referrer"}});
  }
  if (req.method!=="GET") return erroreRotta(405);
  const g=romaGiorno(new Date(ora));
  const slot=admin ? null : await lettura(st,"eventi","calendario",g,ora);
  const headers={"cache-control":"no-store"};
  if (slot?.valore) return Response.json(slot.valore,{headers});
  const c=await st.get(key)||base;
  if (!admin) {
    const risposta={versione:1,eventi:visibili(c,g)};
    slot?.salva(risposta);
    return Response.json(risposta,{headers});
  }
  return new Response(pannello(c,g),{headers:{"content-type":"text/html;charset=utf-8","cache-control":"no-store","referrer-policy":"no-referrer","content-security-policy":"default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'; form-action 'self'"}});
}
