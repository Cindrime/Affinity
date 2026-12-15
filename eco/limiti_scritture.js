import {base_limiti_scritture as base,campi,validaScritture as valida} from './limiti_versionati_5a.js';
const key='cfg:limiti-scritture';
const predefinito=base??{version:1,attivo:false,pareri:5,segnalazioni:10,amicizie:20,inviti:20};
const leggi=async st=>{
  const c=await st.get(key);
  return valida(c)?c:predefinito;
};

export async function supera(st,id,campo,giorno) {
  const cfg=await leggi(st);
  if (!cfg.attivo) return false;
  return st.transaction(async tx=>{
    const k='limiti5a:'+id+':'+campo;
    const dato=await tx.get(k);
    const n=dato?.giorno===giorno ? dato.n : 0;
    if (n>=cfg[campo]) return true;
    await tx.put(k,{giorno,n:n+1});
    return false;
  });
}

export async function gestisciLimiti(req,st,token) {
  const u=new URL(req.url);
  if (!token || u.searchParams.get('k')!==token) return new Response(null,{status:403});
  if(!base) return new Response(null,{status:503});
  if (req.method==='POST') {
    if (req.headers.get('origin')!==u.origin) return new Response(null,{status:403});
    const f=await req.formData().catch(()=>null);
    if (!['0','1'].includes(f?.get('attivo'))) return new Response(null,{status:400});
    const c={version:1,attivo:f.get('attivo')==='1'};
    for (const k of campi) c[k]=Number(f.get(k));
    if (!valida(c)) return new Response(null,{status:400});
    await st.put(key,c);
    return Response.redirect(req.url,303);
  }
  if (req.method!=='GET') return new Response(null,{status:405});
  const c=await leggi(st);
  const headers={'cache-control':'no-store','referrer-policy':'no-referrer'};
  if (u.searchParams.has('json')) return Response.json(c,{headers});
  return new Response(`<meta charset=utf-8><h1>Limiti giornalieri per giocatore</h1>
    <p>Azzeramento a mezzanotte di Roma. Restano i massimi di 5 pareri e 10 segnalazioni di problemi.</p>
    <form method=post><select name=attivo><option value=0>Spenti</option><option value=1 ${c.attivo?'selected':''}>Attivi</option></select>
    ${campi.map(k=>`<p><label>${k} <input required type=number min=1 max=100 name="${k}" value="${c[k]}"></label></p>`).join('')}
    <button>Salva</button></form>`,{headers:{...headers,'content-type':'text/html;charset=utf-8',
      'content-security-policy':"default-src 'none'; frame-ancestors 'none'; form-action 'self'"}});
}
