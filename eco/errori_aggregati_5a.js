const prefisso='errori-aggregati:v1:';
const giorno=ora=>new Date(ora).toISOString().slice(0,10);
const attivo=async st=>(await st.get('cfg:errori-aggregati:v1'))?.attivo!==false;
const tipi=['StateError','FormatException','SocketException','TimeoutException','RangeError','TypeError','FlutterError','ArgumentError'];

export async function aggrega(st,msg,ver,h,ora) {
  if(!await attivo(st)) return;
  const tipo=tipi.find(t=>msg.startsWith(t)) || 'Altro';
  const versione=/^\d{1,3}\.\d{1,3}\.\d{1,3}(?:\+\d{1,8})?$/.test(ver)?ver:'n.d.';
  const k=prefisso+giorno(ora)+':'+versione+':'+tipo+':'+h;
  await st.transaction(async tx=>{
    await tx.put(k,(await tx.get(k) || 0)+1);
  });
}

export async function rapporto(st,ora) {
  const dal=giorno(ora-29*86400000), righe=new Map();
  let start=prefisso;
  for(;;) {
    const pagina=await st.list({prefix:prefisso,start,limit:128});
    const scaduti=[];
    for(const [k,n] of pagina) {
      start=k+'\0';
      const [data,versione,tipo]=k.slice(prefisso.length).split(':');
      if(data<dal) {scaduti.push(k);continue;}
      const id=versione+':'+tipo;
      const r=righe.get(id) || {versione,tipo,invii:0,distintiPerGiorno:0};
      r.invii+=n;
      r.distintiPerGiorno++;
      righe.set(id,r);
    }
    if(scaduti.length) await st.delete(scaduti);
    if(pagina.size<128) break;
  }
  return await attivo(st)?[...righe.values()]:null;
}

export async function vistaErrori(env,token) {
  const rac=env.RACCOLTA.get(env.RACCOLTA.idFromName('principale'));
  const r=await rac.fetch(new Request('https://interno/errori-aggregati-int',{headers:{'x-admin':token}}));
  if(!r.ok) return '';
  const righe=await r.json();
  if(!righe) return '';
  return '<details><summary>Errori app · ultimi 30 giorni UTC</summary><table><tr><th>Versione</th><th>Tipo</th><th>Invii</th><th>Distinti per giorno, sommati</th></tr>'+
    righe.map(x=>'<tr><td>'+x.versione+'</td><td>'+x.tipo+'</td><td>'+x.invii+'</td><td>'+x.distintiPerGiorno+'</td></tr>').join('')+'</table></details>';
}
