import {base_bentornato as base,soglia} from './config_giocatori_5a.js';
const key='cfg:bentornato';
const leggi=async st=>{
  const c=await st.get(key);
  return c?.version===base.version && soglia(c.giorni) && typeof c.attivo==='boolean'?c:base;
};

export async function alRientro(st,id,lingua,ora){
  if(!base) return {};
  const c=await leggi(st);
  if(!c.attivo) return {};
  const k='rientro:'+id;
  return st.transaction(async tx=>{
    const precedente=await tx.get(k);
    if(!Number.isFinite(precedente)||ora>precedente) await tx.put(k,ora);
    if(!Number.isFinite(precedente)||ora-precedente<c.giorni*86400000) return {};
    const codice=String(lingua).toLowerCase().split('-')[0];
    const l=codice==='pt'?'pt-BR':codice;
    const messaggio=Object.hasOwn(base.testi,l)?base.testi[l]:base.testi.it;
    return {bentornato:{version:base.version,messaggio}};
  });
}

export async function gestisciRientro(req,st,token){
  const u=new URL(req.url);
  if(!token || u.searchParams.get('k')!==token) return new Response(null,{status:403});
  if(!base) return new Response(null,{status:503});
  if(req.method==='POST'){
    if(req.headers.get('origin')!==u.origin) return new Response(null,{status:403});
    const f=await req.formData().catch(()=>null);
    const giorni=Number(f?.get('giorni'));
    if(!soglia(giorni)||!['0','1'].includes(f?.get('attivo'))) return new Response(null,{status:400});
    await st.put(key,{version:base.version,attivo:f.get('attivo')==='1',giorni});
    return Response.redirect(req.url,303);
  }
  if(req.method!=='GET') return new Response(null,{status:405});
  const {version,attivo,giorni}=await leggi(st);
  const headers={'cache-control':'no-store','referrer-policy':'no-referrer'};
  if(u.searchParams.has('json')) return Response.json({version,attivo,giorni},{headers});
  return new Response(`<meta charset=utf-8><h1>Bentornato</h1>
    <p>Tempo tra due aperture del profilo mentre la funzione è attiva. Il primo accesso avvia il conteggio.</p>
    <form method=post><label>Giorni completi <input required type=number min=1 max=365 name=giorni value="${giorni}"></label>
    <select name=attivo><option value=0>Spento</option><option value=1 ${attivo?'selected':''}>Attivo</option></select>
    <button>Salva</button></form>`,{headers:{...headers,'content-type':'text/html;charset=utf-8',
      'content-security-policy':"default-src 'none'; form-action 'self'; frame-ancestors 'none'"}});
}
