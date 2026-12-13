const key='registro-backup:v1';
const riga=(meta,byte)=>({quando:meta.quando,byte,esito:meta.errori?.length?'incompleto':'ok'});
const recenti=righe=>righe.sort((a,b)=>Date.parse(b.quando)-Date.parse(a.quando)).slice(0,30);
async function precedenti(st){
  const storico=await st.get(key);
  if (storico) return storico.righe;
  return recenti([...(await st.list({prefix:'bm:'})).values()].map(m=>riga(m,null)));
}
export async function registraBackup(st,meta,byte){
  const prima=await precedenti(st);
  await st.transaction(async tx=>{
    const righe=(await tx.get(key))?.righe ?? prima.filter(r=>r.quando!==meta.quando);
    await tx.put(key,{version:1,righe:recenti([riga(meta,byte),...righe])});
  });
}
export async function rapportoBackup(st,ora=Date.now()){
  const backup=await precedenti(st);
  const avviso=!backup.length?'vuoto':ora-Date.parse(backup[0].quando)>36*3600000?'scaduto':
    backup[0].esito!=='ok'?'incompleto':null;
  return {backup,avviso};
}
