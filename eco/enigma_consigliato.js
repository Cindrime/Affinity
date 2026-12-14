import {base_enigma_consigliato as base,calendarioIndisponibile} from './calendari_versionati_5a.js';
import {romaGiorno} from './temi_feste.js';

const key='cfg:enigma-consigliato';
import {percorsi,enigmi} from './percorsi.js';

// Con catalogo invariato l'ordine è indipendente da richieste, account e riavvii.
const ids=[...new Set(percorsi.classica)].filter(id=>enigmi.has(id)).sort();
export function corrente(ora){
  if (!base) return null;
  const giorno=romaGiorno(new Date(ora));
  const n=Date.parse(giorno)/86400000;
  if(ids.length<=base.giorniSenzaRipetizioni) return {giorno,id:null};
  return {giorno,id:ids[n%ids.length]};
}

export async function consiglio(req,st,token,ora){
  const u=new URL(req.url), admin=u.pathname==='/api/admin/enigma-consigliato';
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
  if(!admin) return Response.json({version:base.version,attivo,...(attivo?corrente(ora):{})},{headers});
  return new Response(`<meta charset=utf-8><h1>Enigma consigliato</h1>
    <p>Cambia a mezzanotte a Roma. Anteprima · ${corrente(ora).id}</p>
    <form method=post><button name=attivo value="${attivo?0:1}">${attivo?'Disattiva':'Attiva'}</button></form>`,
    {headers:{...headers,'content-type':'text/html;charset=utf-8','content-security-policy':"default-src 'none'; form-action 'self'; frame-ancestors 'none'"}});
}
