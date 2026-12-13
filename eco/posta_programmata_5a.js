const lingue=['it','en','es','fr','de','pt-BR'];
const chiave='cfg:posta-programmata:v1';
const prefix='posta-programmata:v1:';
const headers={'cache-control':'no-store','referrer-policy':'no-referrer',
  'content-security-policy':"default-src 'none'; form-action 'self'; frame-ancestors 'none'",
  'content-type':'text/html;charset=utf-8'};

export async function programma(req,st,token,ora) {
  const url=new URL(req.url);
  if(!token || url.searchParams.get('k')!==token) return new Response(null,{status:403});
  if(req.method==='GET') return new Response(`<!doctype html><html lang="it"><meta charset="utf-8">
    <h1>Posta programmata</h1><p>Messaggio senza premi a tutti gli iscritti alla data di invio.
    Arriva alla prima apertura della posta. Per le traduzioni mancanti si usa l’italiano.</p>
    <form method="post"><input type="hidden" name="id" value="${crypto.randomUUID()}">
    <label>Invio UTC <input required type="datetime-local" name="data"></label>
    ${lingue.map(l=>`<p><label>${l} <textarea name="${l}" maxlength="300" ${l==='it'?'required':''}></textarea></label></p>`).join('')}
    <button>Programma</button></form></html>`,{headers});
  if(req.method!=='POST') return new Response(null,{status:405});
  if(req.headers.get('origin')!==url.origin) return new Response(null,{status:403});
  const f=await req.formData().catch(()=>null);
  const data=f?.get('data'), id=f?.get('id'), t=Date.parse(data+'Z');
  const testi=Object.fromEntries(lingue.map(l=>[l,String(f?.get(l)??'').trim()]));
  if(!/^[a-f0-9-]{36}$/.test(id) || !(t>ora) || new Date(t).toISOString().slice(0,16)!==data ||
      !testi.it || Object.values(testi).some(x=>x.length>300 || /[<>]/.test(x)))
    return new Response('Controlla data e testi.',{status:400});
  await st.transaction(async tx=>{
    if(!await tx.get(prefix+id)) await tx.put(prefix+id,{version:1,id,t,testi});
  });
  return new Response('Messaggio programmato.',{headers});
}

export async function consegna(st,id,ora) {
  return st.transaction(async tx=>{
    if((await tx.get(chiave))?.attivo===false) return;
    const u=await tx.get('u:'+id);
    if(!u) return;
    const pronti=[...(await tx.list({prefix})).values()]
      .filter(m=>m.version===1 && m.t<=ora && Date.parse(u.creato)<=m.t).sort((a,b)=>a.t-b.t);
    if(!pronti.length) return;
    const posta=await tx.get('r:'+id) || [];
    const prima=posta.length;
    const l=u.lingua==='pt'?'pt-BR':u.lingua;
    for(const m of pronti) {
      if(posta.length>=50) break;
      const ricevuta='posta-letta:'+id+':'+m.id;
      if(await tx.get(ricevuta)) continue;
      const messaggio=lingue.includes(l) && m.testi[l] || m.testi.it;
      posta.push({id:m.id,messaggio,quando:new Date(m.t).toISOString(),monete:0,punti:0,gettoni:0,scudi:0,oggetto:''});
      await tx.put(ricevuta,true);
    }
    if(posta.length>prima) await tx.put('r:'+id,posta);
  });
}
