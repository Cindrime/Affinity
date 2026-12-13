const archivio='archivio-partite:v1:';
function precedente(e,limite) {
  return e?.tipo==='partita' && typeof e.ricevuto==='string' && Date.parse(e.ricevuto)<limite;
}
function soglia(ora) {
  const data=new Date(ora), mese=data.getUTCMonth();
  data.setUTCFullYear(data.getUTCFullYear()-1);
  if (data.getUTCMonth()!==mese) data.setUTCDate(0);
  return +data;
}

export async function archivioPartite(req,st,token,ora=Date.now()) {
  const url=new URL(req.url), q=url.searchParams;
  if (!token || q.get('k')!==token) return new Response(null,{status:403});
  if ((await st.get('cfg:archivio-partite:v1'))?.attivo===false) return new Response(null,{status:404});
  const ripristino=q.get('vista')==='archivio';
  const [da,a]=ripristino?[archivio,'e:']:['e:',archivio];
  const dopo=q.get('dopo')||'';
  if (dopo && !/^\d{9,16}$/.test(dopo)) return new Response(null,{status:400});
  const limite=soglia(ora);
  if (req.method==='POST') {
    if (req.headers.get('origin')!==url.origin) return new Response(null,{status:403});
    const f=await req.formData().catch(()=>null);
    const ids=f?.getAll('id')||[];
    if (f?.get('conferma')!=='si' || !ids.length || ids.length>100 ||
        ids.some(id=>typeof id!=='string'|| !/^\d{9,16}$/.test(id))) return new Response(null,{status:400});
    // Solo le chiavi mostrate. Un secondo clic non deve prendere la pagina successiva.
    for (const id of new Set(ids)) await st.transaction(async tx=>{
      const e=await tx.get(da+id);
      if (!precedente(e,limite) || await tx.get(a+id)!==undefined) return;
      await tx.put(a+id,e);
      await tx.delete(da+id);
    });
    return Response.redirect(req.url,303);
  }
  if (req.method!=='GET') return new Response(null,{status:405});
  const eventi=await st.list({prefix:da,start:da+dopo+'\0',limit:101});
  const ids=[];
  let byte=0,ultimo;
  for (const [k,e] of [...eventi].slice(0,100)) {
    ultimo=k.slice(da.length);
    if (!/^\d{9,16}$/.test(ultimo) || !precedente(e,limite)) continue;
    ids.push(ultimo);
    byte+=new TextEncoder().encode(JSON.stringify(e)).length;
  }
  const pagina={version:1,partite:ids.length,byte,dopo:eventi.size>100?ultimo:null};
  const headers={'cache-control':'no-store','referrer-policy':'no-referrer','x-frame-options':'DENY'};
  if (q.has('json')) return Response.json(pagina,{headers});
  const link=(vista,cursore='')=>'?k='+encodeURIComponent(token)+'&amp;vista='+vista+'&amp;dopo='+cursore;
  const azione=ripristino?'Ripristina':'Archivia';
  return new Response('<meta charset=utf-8><h1>Partite oltre 12 mesi</h1>'+
    '<a href="'+link('attive')+'">Attive</a> · <a href="'+link('archivio')+'">Archivio</a>'+
    '<p>In questa pagina '+ids.length+' partite, '+byte+' byte JSON. Lo spostamento cambia la cronologia attiva e le ricostruzioni, senza liberare spazio totale.</p>'+
    (ids.length?'<form method=post>'+ids.map(id=>'<input type=hidden name=id value="'+id+'">').join('')+
    '<label><input type=checkbox name=conferma value=si required>Confermo per questa pagina</label> <button>'+azione+'</button></form>':'')+
    (pagina.dopo?'<a href="'+link(ripristino?'archivio':'attive',pagina.dopo)+'">Successiva</a>':''),
    {headers:{...headers,'content-type':'text/html;charset=utf-8'}});
}
