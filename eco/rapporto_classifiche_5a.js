// Le leghe conservano i punti settimanali. Per il mese conserviamo i punti
// delle singole partite per giorno, senza testo, nome o risposta del giocatore.
export async function registraPunti(st,id,oggi,punti) {
  const k='punti5:'+id, mese=oggi.slice(0,7);
  await st.transaction(async tx=>{
    if(!await tx.get('inizio-punti5:v1')) await tx.put('inizio-punti5:v1',oggi);
    const precedente=await tx.get(k);
    const giorni=precedente?.mese===mese ? precedente.giorni : {};
    (giorni[oggi]??=[]).push(punti);
    await tx.put(k,{version:1,mese,giorni});
  });
}

export async function rapportoClassifiche(st,sett,mese) {
  if((await st.get('cfg:rapporto-classifiche:v1'))?.attivo===false) return new Response(null,{status:404});
  const differenze=[];
  const settimanali=new Map(), mensili=new Map();
  for(const lg of (await st.list({prefix:'lg:'+sett+':'})).values()) {
    for(const [id,m] of Object.entries(lg.membri)) settimanali.set(id,m.p);
  }
  for(const [k,r] of await st.list({prefix:'punti5:'})) {
    if(r.mese===mese) mensili.set(k.slice(7),Object.values(r.giorni).flat().reduce((s,p)=>s+p,0));
  }
  const dal=await st.get('inizio-punti5:v1');
  const parziale=!dal || dal.slice(0,7)>=mese;
  for(const [periodo,prefix,attesi] of [['settimana','pw:'+sett+':',settimanali],['mese','pm:'+mese+':',mensili]]) {
    const righe=await st.list({prefix});
    for(const id of new Set([...attesi.keys(),...[...righe.keys()].map(k=>k.slice(prefix.length))])) {
      const punti=attesi.get(id)??0, trovati=righe.get(prefix+id)??0;
      // Senza storico completo un totale maggiore può includere partite precedenti.
      if(punti===trovati || (periodo==='mese' && parziale && trovati>punti)) continue;
      if(await st.get('u:'+id)) differenze.push({periodo,id,attesi:punti,trovati});
    }
  }
  return Response.json({sett,mese,meseParziale:parziale,dal:dal??null,differenze},
    {headers:{'cache-control':'no-store'}});
}
