import dati from './durata_sessioni.json' with {type:'json'};
import {leggiRegolaApi,giorniValidi as valida} from './regole_api_5a.js';
const base=leggiRegolaApi('durata_sessioni',dati);
const key='cfg:durata-sessioni';
export async function giorniSessione(st){
  const v=await st.get(key);
  return v?.version===1 && valida(v.giorni)?v.giorni:base.giorni;
}
export async function durataSessioni(req,st,token){
  const u=new URL(req.url);
  if(!token||u.searchParams.get('k')!==token) return new Response(null,{status:403});
  if(req.method==='POST'){
    if(req.headers.get('origin')!==u.origin) return new Response(null,{status:403});
    const f=await req.formData().catch(()=>null);
    const giorni=Number(f?.get('giorni'));
    if(!valida(giorni)) return Response.json({errore:'giorni'},{status:400});
    await st.put(key,{version:1,giorni});
    return Response.redirect(req.url,303);
  }
  if(req.method!=='GET') return new Response(null,{status:405});
  return new Response(`<meta charset=utf-8><h1>Durata delle nuove sessioni</h1>
    <form method=post><label>Giorni (da 1 a 30) <input type=number min=1 max=30 required name=giorni value="${await giorniSessione(st)}"></label>
    <button>Salva</button></form>`,{headers:{'content-type':'text/html; charset=utf-8','cache-control':'no-store','referrer-policy':'no-referrer'}});
}
