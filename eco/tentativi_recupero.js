import base from './tentativi_recupero.json' with {type:'json'};
const key='cfg:tentativi-recupero', oraMs=3600000;
function valida(v) {
  return v?.version===1 && typeof v.attivo==='boolean' && Number.isInteger(v.massimo) &&
    v.massimo>=1 && v.massimo<=50 && Number.isInteger(v.secondi) && v.secondi>=1 && v.secondi<=900;
}
async function config(st) {
  const v=await st.get(key);
  return valida(v)?v:base;
}

export async function verificaCodice(st,id,email,hash,ora) {
  return st.transaction(async tx=>{
    const cfg=await config(tx), k='tentativi-recupero:'+id;
    const errori=cfg.attivo?((await tx.get(k))??[]).filter(t=>t>ora-oraMs):[];
    if(errori.length>=cfg.massimo) return 429;
    if(errori.length && ora-errori.at(-1)<Math.min(oraMs,cfg.secondi*1000*2**(errori.length-1))) return 429;
    const r=await tx.get('rc:'+email);
    if(!r || ora-r.t>900000 || r.n>=5) return 410;
    if(hash===r.h) return 200;
    await tx.put('rc:'+email,{...r,n:r.n+1});
    if(cfg.attivo) await tx.put(k,[...errori,ora]);
    return 400;
  });
}

export async function pannelloTentativi(req,st,token) {
  const u=new URL(req.url);
  if(!token || u.searchParams.get('k')!==token) return new Response(null,{status:403});
  if(req.method==='POST'){
    if(req.headers.get('origin')!==u.origin) return new Response(null,{status:403});
    const f=await req.formData().catch(()=>null);
    const v={version:1,attivo:f?.has('attivo'),massimo:Number(f?.get('massimo')),secondi:Number(f?.get('secondi'))};
    if(!valida(v)) return Response.json({errore:'limiti'},{status:400});
    await st.put(key,v);
    return Response.redirect(req.url,303);
  }
  if(req.method!=='GET') return new Response(null,{status:405});
  const v=await config(st);
  return new Response(`<meta charset=utf-8><h1>Recupero password</h1><form method=post>
    <label>Errori per account in un’ora <input type=number name=massimo min=1 max=50 value="${v.massimo}" required></label>
    <label>Prima attesa in secondi (raddoppia a ogni errore) <input type=number name=secondi min=1 max=900 value="${v.secondi}" required></label>
    <label><input type=checkbox name=attivo ${v.attivo?'checked':''}>Attiva</label><button>Salva</button></form>`,
    {headers:{'content-type':'text/html; charset=utf-8','cache-control':'no-store','referrer-policy':'no-referrer'}});
}
