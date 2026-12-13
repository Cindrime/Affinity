import {solaLettura} from './sola_lettura_5a.js';
const key='registro:errori:v1';
export async function registro(req,st,token){
  const u=new URL(req.url);
  if(!token) return new Response(null,{status:403});
  if(u.pathname==='/api/admin/errori' && req.method==='GET' && u.searchParams.get('k')===token){
    return Response.json({version:1,errori:await st.get(key)||[]},{headers:{'cache-control':'private,no-store','referrer-policy':'no-referrer'}});
  }
  if(u.pathname!=='/interno/errore6'||req.method!=='POST'||req.headers.get('x-admin')!==token)
    return new Response(null,{status:403});
  const {stato,area}=await req.json();
  if(!Number.isInteger(stato)||stato<500||stato>599||!['account','gestione','altro'].includes(area)) return new Response(null,{status:400});
  // in «Sola lettura» non si scrive nulla, nemmeno il registro (i 503 sono voluti)
  if(await solaLettura(st)) return new Response(null,{status:204});
  await st.transaction(async tx=>{
    const righe=await tx.get(key)||[];
    await tx.put(key,[{minuto:Math.floor(Date.now()/60000),area,stato},...righe.slice(0,99)]);
  });
  return new Response(null,{status:204});
}
export async function osserva(req,env,ctx,esegui){
  const path=new URL(req.url).pathname;
  const salva=async stato=>{
    const area=path.startsWith('/api/acc/')?'account':path.startsWith('/api/gestione/')?'gestione':'altro';
    await env.UTENTI.get(env.UTENTI.idFromName('utenti')).fetch(new Request('https://x/interno/errore6',{
      method:'POST',headers:{'x-admin':env.AFFINITY_TOKEN},body:JSON.stringify({area,stato})}));
  };
  let stato=500;
  try {const r=await esegui(); stato=r.status; return r;}
  finally {
    if(stato>=500 && env.AFFINITY_TOKEN) {
      const t=salva(stato).catch(()=>{});
      if(ctx?.waitUntil) ctx.waitUntil(t); else await t;
    }
  }
}
