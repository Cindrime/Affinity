import {filtro_nick_5a as base} from './cataloghi_lotti_5a.js';
const chiave='cfg:filtro-nick:v1';
const catalogo=[...base.vietate,...base.facoltative];
export async function offensivo(st,nome,precedente) {
  const config=await st.get(chiave) ?? base;
  const n=String(nome).toLowerCase().replace(/[-._0-9]/g,'');
  if (base.version!==1 || config.attivo===false) return precedente.test(n);
  return (config.vietate ?? base.vietate).includes(n);
}
export async function filtroAdmin(req,st,token) {
  const url=new URL(req.url);
  if(!token || url.searchParams.get('k')!==token) return new Response(null,{status:403});
  if(base.version!==1) return new Response(null,{status:503});
  if(req.method==='POST'){
    if(req.headers.get('origin')!==url.origin) return new Response(null,{status:403});
    const f=await req.formData().catch(()=>null);
    if(f?.get('version')!=='1') return new Response(null,{status:400});
    const elenco=f.getAll('vietate');
    if(elenco.some(x=>!catalogo.includes(x))) return new Response(null,{status:400});
    await st.transaction(async tx=>{
      const prima=await tx.get(chiave) ?? {attivo:true};
      await tx.put(chiave,{...prima,version:1,vietate:[...new Set(elenco)]});
    });
    return Response.redirect(req.url,303);
  }
  if(req.method!=='GET') return new Response(null,{status:405});
  const scelte=(await st.get(chiave))?.vietate ?? base.vietate;
  const campi=catalogo.map(x=>'<label><input type=checkbox name=vietate value="'+x+'" '+(scelte.includes(x)?'checked':'')+'>'+x+'</label><br>');
  return new Response('<meta charset=utf-8><h1>Nickname offensivi</h1><p>Seleziona i nomi interi da bloccare.</p><form method=post><input type=hidden name=version value=1>'+campi.join('')+'<button>Salva</button></form>',
    {headers:{'content-type':'text/html;charset=utf-8','cache-control':'no-store','referrer-policy':'no-referrer','content-security-policy':"default-src 'none'; frame-ancestors 'none'; form-action 'self'"}});
}
