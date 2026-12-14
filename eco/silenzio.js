import {base_silenzio as base} from './config_giocatori_5a.js';
const fascia=base??{version:1,attivo:false,dalle:8,alle:22};
const key='cfg:silenzio';
export function fusoValido(fuso){
  if(typeof fuso!=='string'||fuso.length>64||!fuso) return null;
  try {return new Intl.DateTimeFormat('en',{timeZone:fuso}).resolvedOptions().timeZone;}
  catch {return null;}
}
export function consentito(fuso,ora){
  const timeZone=fusoValido(fuso);
  if(!timeZone) return false;
  const h=Number(new Intl.DateTimeFormat('en-GB',{timeZone,hour:'2-digit',hourCycle:'h23'}).format(ora));
  return h>=fascia.dalle && h<fascia.alle;
}
export async function filtraOrario(st,telefoni,ora){
  const cfg=await st.get(key)??fascia;
  if(cfg.version!==fascia.version||cfg.attivo!==true) return telefoni;
  const zone=new Map();
  return telefoni.filter(([,v])=>{
    const f=v?.fuso;
    if(!zone.has(f)) zone.set(f,consentito(f,ora));
    return zone.get(f);
  });
}
export async function pannelloSilenzio(req,st,token){
  const u=new URL(req.url);
  if(!token||u.searchParams.get('k')!==token) return new Response(null,{status:403});
  if(!base) return new Response(null,{status:503});
  if(req.method==='POST'){
    if(req.headers.get('origin')!==u.origin) return new Response(null,{status:403});
    const f=await req.formData().catch(()=>null);
    if(!['0','1'].includes(f?.get('attivo'))) return new Response(null,{status:400});
    await st.put(key,{version:1,attivo:f.get('attivo')==='1'});
    return Response.redirect(req.url,303);
  }
  if(req.method!=='GET') return new Response(null,{status:405});
  const attivo=(await st.get(key))?.attivo===true;
  return new Response(`<meta charset=utf-8><h1>Silenzio notturno</h1>
    <p>Se attivo, invia solo dalle 8 alle 22 locali, escluse le 22. I telefoni senza fuso vengono saltati.</p>
    <form method=post><button name=attivo value="${attivo?0:1}">${attivo?'Disattiva':'Attiva'}</button></form>`,
    {headers:{'content-type':'text/html; charset=utf-8','cache-control':'no-store','referrer-policy':'no-referrer'}});
}
