import base from './versione_minima.json' with {type:'json'};
const key='cfg:versione-minima';
const valida=v=>typeof v==='string' && /^(?:0|[1-9]\d{0,8})(?:\.(?:0|[1-9]\d{0,8})){2}$/.test(v);

function precedente(v,minima) {
  if(!valida(v)||!valida(minima)) return false;
  const parti=v.split('.').map(Number), limite=minima.split('.').map(Number);
  const i=parti.findIndex((n,i)=>n!==limite[i]);
  return i>=0 && parti[i]<limite[i];
}

export async function versioneMinima(req,st,token) {
  const u=new URL(req.url), admin=u.pathname==='/api/admin/versione-minima';
  const headers={'cache-control':'no-store','referrer-policy':'no-referrer'};
  if(admin && (!token || u.searchParams.get('k')!==token)) return new Response(null,{status:403});
  if(admin && req.method==='POST'){
    if(req.headers.get('origin')!==u.origin) return new Response(null,{status:403});
    const f=await req.formData().catch(()=>null);
    const minima=f?.get('minima'), attivo=f?.has('attivo');
    if(!f || (!valida(minima) && (attivo || minima!==''))) return Response.json({errore:'versione'},{status:400});
    await st.put(key,{version:1,attivo,obbligatoria:attivo && f.has('obbligatoria'),minima:minima||null});
    return Response.redirect(req.url,303);
  }
  if(req.method!=='GET') return new Response(null,{status:405});
  const cfg=await st.get(key);
  const minima=cfg?.version===1 && valida(cfg.minima)?cfg.minima:null;
  const attivo=!!minima && cfg.attivo===true;
  const obbligatoria=attivo && cfg.obbligatoria===true;
  if(admin) return new Response(`<meta charset=utf-8><h1>Versione minima</h1>
    <form method=post><label>Versione (es. 1.2.0) <input name=minima value="${minima??''}"></label>
    <label><input type=checkbox name=attivo ${attivo?'checked':''}>Mostra avviso</label>
    <label><input type=checkbox name=obbligatoria ${obbligatoria?'checked':''}>Richiedi aggiornamento per continuare sotto questa versione</label><button>Salva</button></form>`,
    {headers:{...headers,'content-type':'text/html; charset=utf-8'}});
  const aggiorna=attivo && precedente(u.searchParams.get('versione'),minima);
  return Response.json({version:1,attivo,minima:attivo?minima:null,aggiorna,obbligatoria:aggiorna && obbligatoria,testi:aggiorna?base.testi:null},{headers});
}
