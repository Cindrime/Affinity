const roma = new Intl.DateTimeFormat('sv-SE',{timeZone:'Europe/Rome'});
// Una riga per giorno civile. Un attivo ha almeno una partita registrata.
// Nuovi e tornati sono i due gruppi di attivi, distinti per data di iscrizione.
export async function attivi(st,ora,giorni=30) {
  const fine=Date.parse(roma.format(ora));
  const righe=new Map();
  for(let i=giorni-1;i>=0;i--) {
    const giorno=new Date(fine-i*86400000).toISOString().slice(0,10);
    righe.set(giorno,{giorno,attivi:0,nuovi:0,tornati:0});
  }
  const inizio='lgd:'+righe.keys().next().value+':';
  let start=inizio;
  for (;;) {
    const pagina=await st.list({prefix:'lgd:',start,limit:100});
    if(!pagina.size) break;
    const profili=await st.get([...pagina.keys()].map(k=>'u:'+k.slice(15)));
    for(const [k,n] of pagina) {
      start=k+'\0';
      const r=righe.get(k.slice(4,14));
      const data=Date.parse(profili.get('u:'+k.slice(15))?.creato);
      if(!r || !(n>0) || !Number.isFinite(data)) continue;
      const iscrizione=roma.format(data);
      if(iscrizione>r.giorno) continue;
      r.attivi++;
      if(iscrizione===r.giorno) r.nuovi++;
      else r.tornati++;
    }
    if(pagina.size<100) break;
  }
  return [...righe.values()];
}

export async function rapportoAttivi(st,ora,csv) {
  if((await st.get('cfg:attivi-csv:v1'))?.attivo===false) return new Response(null,{status:404});
  const righe=await attivi(st,ora);
  const headers={'cache-control':'no-store'};
  if(!csv) return Response.json({giorni:righe},{headers});
  const testo=['giorno,attivi,nuovi,tornati',...righe.map(r=>[r.giorno,r.attivi,r.nuovi,r.tornati].join(','))];
  return new Response(testo.join('\r\n')+'\r\n',{headers:{...headers,'content-type':'text/csv;charset=utf-8',
    'content-disposition':'attachment; filename="attivi.csv"'}});
}
