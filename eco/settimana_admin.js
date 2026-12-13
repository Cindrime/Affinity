// Settimana corrente da lunedì a Roma. Confrontiamo il giorno civile anche nei cambi d'ora.
const roma=new Intl.DateTimeFormat('sv-SE',{timeZone:'Europe/Rome'});
export async function settimanaAdmin(st,ora,utenti) {
  const lunedi=new Date(roma.format(ora)+'T12:00Z');
  lunedi.setUTCDate(lunedi.getUTCDate()-(lunedi.getUTCDay()+6)%7);
  const dal=roma.format(lunedi);
  async function conta(prefix,data,accetta=()=>true,start=prefix) {
    let n=0;
    for(;;) {
      const pagina=await st.list({prefix,start,limit:250});
      for(const v of pagina.values()){
        if(!accetta(v)) continue;
        const t=Date.parse(v[data]);
        if(Number.isFinite(t) && t<=ora && roma.format(t)>=dal) n++;
      }
      if(pagina.size<250) return n;
      start=[...pagina.keys()].at(-1)+'\u0000';
    }
  }
  if(utenti) return {nuoviGiocatori:await conta('u:','creato'),pareri:await conta('par:','quando')};
  return {
    partite:await conta('e:','ricevuto',v=>v.tipo==='partita'),
    dailyCompletati:await conta('de:','quando',v=>v.risolta===true && !v.sospetto,'de:'+dal+':')
  };
}

export async function riepilogoAdmin(req,ut,rac,token) {
  if(req.method!=='GET') return new Response(null,{status:405});
  const ora=Date.now();
  const dati=await Promise.all([ut,rac].map(async db=>{
    const r=await db.fetch(new Request('https://x/api/acc/admin-conteggi-settimana?ora='+ora,{headers:{'x-admin':token}}));
    if(!r.ok) return null;
    return r.json();
  }));
  if(dati.includes(null)) return Response.json({errore:'indisponibile'},{status:503});
  const [{nuoviGiocatori,pareri},{partite,dailyCompletati}]=dati;
  return Response.json({nuoviGiocatori,partite,dailyCompletati,pareri});
}
