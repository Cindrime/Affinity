const tipi = ['daily','tornei','amici'];
const chiave = id => 'preferenze-push:'+id;
function leggi(dati) {
  return Object.fromEntries(tipi.map(tipo=>[tipo,dati?.[tipo]!==false]));
}

export async function preferenze(st,id,metodo,b) {
  const k=chiave(id);
  if (metodo==='GET') return Response.json(leggi(await st.get(k)));
  if (!b || !Object.keys(b).length || Object.entries(b).some(([t,v])=>!tipi.includes(t)||typeof v!=='boolean'))
    return Response.json({errore:'preferenze'},{status:400});
  return Response.json(await st.transaction(async tx=>{
    const valori={...leggi(await tx.get(k)),...b};
    await tx.put(k,valori);
    return valori;
  }));
}

export async function destinatari(st,tipo) {
  const categoria=tipo==='torneo'?'tornei':tipo;
  const tutti=[...await st.list({prefix:'pt:'})];
  if (!tipi.includes(categoria)) return tutti;
  const chiavi=[...new Set(tutti.filter(([,v])=>v?.id).map(([,v])=>chiave(v.id)))];
  const regole=new Map();
  for(let i=0;i<chiavi.length;i+=100)
    for(const [k,v] of await st.get(chiavi.slice(i,i+100))) regole.set(k,v);
  return tutti.filter(([,v])=>!v?.id || regole.get(chiave(v.id))?.[categoria]!==false);
}
