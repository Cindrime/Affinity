// I contatori precedenti misurano anche chi torna dopo il settimo giorno.
// Le tre finestre esatte partono insieme, senza attribuire zeri ai dati storici.
export async function ritornoGiocatori(st, ora = Date.now()) {
  const oggi = Date.parse(new Date(ora).toLocaleDateString('sv-SE',{timeZone:'Europe/Rome'}));
  const periodi = [1,7,30].map(giorni => ({giorni,installazioni:0,ritorni:0}));
  for (const [k,v] of await st.list({prefix:'imb:'})) {
    const eta = (oggi - Date.parse(k.slice(4)))/86400000;
    for (const p of periodi) {
      if (!(eta > p.giorni)) continue;
      for (const gruppo of [v.app,v.web]) {
        if (!gruppo?.baseRitorni) continue;
        p.installazioni += gruppo.baseRitorni;
        p.ritorni += gruppo['esatto'+p.giorni] || 0;
      }
    }
  }
  return periodi.map(p=>({...p,percentuale:p.installazioni ? Math.round(10000*p.ritorni/p.installazioni)/100 : null}));
}
