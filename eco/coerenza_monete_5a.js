// Saldo e movimenti dello stesso conto vanno letti nella stessa transazione.
async function confronta(tx,key) {
  const saldo=await tx.get(key);
  if (!saldo) return null;
  const id=key.slice(4), prefix='mv:'+id+':';
  let start, somma=0, n=0, anomalia=false;
  do {
    const pagina=await tx.list({prefix,limit:100,...(start?{start}:{})});
    for(const [k,m] of pagina){
      start=k+'\0';
      n++;
      if(!Number.isSafeInteger(m?.monete)) return {id,errore:'movimento_non_valido'};
      somma+=m.monete;
      if(m.n!==n || m.saldoDopo!==somma) anomalia=true;
    }
    if(pagina.size<100) break;
  } while(true);
  if(!Number.isSafeInteger(saldo.monete)) return {id,errore:'saldo_non_valido'};
  if(n!==saldo.seq || !n) anomalia=true;
  const differenza=saldo.monete-somma;
  return differenza || anomalia ? {id,saldo:saldo.monete,somma,differenza,anomalia} : null;
}

export async function rapportoMonete(st,dopo) {
  if((await st.get('cfg:coerenza-monete:v1'))?.attivo===false)
    return Response.json({errore:'non_trovato'},{status:404});
  const conti=await st.list({prefix:'eco:',limit:51,...(dopo?{start:'eco:'+dopo+'\0'}:{})});
  const chiavi=[...conti.keys()].slice(0,50);
  const differenze=[];
  for(const key of chiavi){
    const r=await st.transaction(tx=>confronta(tx,key));
    if(r) differenze.push(r);
  }
  return Response.json({conti:chiavi.length,differenze,dopo:conti.size>50?chiavi.at(-1).slice(4):null},
    {headers:{'cache-control':'no-store'}});
}
