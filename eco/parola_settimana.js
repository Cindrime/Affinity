import {base_parola_settimana as base,calendarioIndisponibile} from './calendari_versionati_5a.js';
import {romaGiorno} from './temi_feste.js';

const key='cfg:parola-settimana';
export function corrente(ora,codice) {
  if (!base) return null;
  // Contare giorni civili evita lo scarto di un'ora al cambio di stagione.
  const giorno=Date.parse(romaGiorno(new Date(ora)));
  const lunedi=giorno-((new Date(giorno).getUTCDay()+6)%7)*86400000;
  const n=(lunedi-Date.parse(base.inizio))/604800000;
  const l=String(codice).toLowerCase().split('-')[0];
  const lingua=l==='pt'?'pt-BR':['en','fr','de','es'].includes(l)?l:'it';
  const ciclo=base.settimane;
  const parola=ciclo[((n%ciclo.length)+ciclo.length)%ciclo.length][lingua];
  return {lingua,parola,dal:new Date(lunedi).toISOString().slice(0,10)};
}

export async function parolaSettimana(req,st,token,ora){
  const u=new URL(req.url), admin=u.pathname==='/api/admin/parola-settimana';
  if(admin && (!token || u.searchParams.get('k')!==token)) return new Response(null,{status:403});
  if (!base) return calendarioIndisponibile(admin,req.method);
  if(admin && req.method==='POST'){
    if(req.headers.get('origin')!==u.origin) return new Response(null,{status:403});
    const f=await req.formData().catch(()=>null);
    if(!['0','1'].includes(f?.get('attivo'))) return new Response(null,{status:400});
    await st.put(key,{version:base.version,attivo:f.get('attivo')==='1'});
    return Response.redirect(req.url,303);
  }
  if(req.method!=='GET') return new Response(null,{status:405});
  const cfg=await st.get(key)??base;
  const attivo=cfg.version===base.version && cfg.attivo===true;
  const headers={'cache-control':'no-store','referrer-policy':'no-referrer'};
  if(!admin) return Response.json({version:base.version,attivo,...(attivo?corrente(ora,u.searchParams.get('lingua')):{})},{headers});
  return new Response(`<meta charset=utf-8><h1>Parola della settimana</h1>
    <p>Ciclo di sei settimane, ogni lunedì a mezzanotte a Roma. Anteprima · ${corrente(ora,'it').parola}</p>
    <form method=post><button name=attivo value="${attivo?0:1}">${attivo?'Disattiva':'Attiva'}</button></form>`,
    {headers:{...headers,'content-type':'text/html;charset=utf-8','content-security-policy':"default-src 'none'; form-action 'self'; frame-ancestors 'none'"}});
}
