import {VOCI} from './config.js';
const fonti=new Set([...Object.keys(VOCI),'partita','regalo','regalo-ad-amico','acquisto','pass',
  'duello','duello-classificato','ruota','plus-monete','forziere','espansione','torneo-creazione',
  'torneo-iscrizione','torneo-premio','torneo-rimborso','torneo-rimborso-creazione','acquisto-aethra']);

// Ultimi sette giorni. Il saldo migrato non è un guadagno e i nomi liberi non escono.
export async function rapportoMonete(st,ora) {
  const perFonte=Object.create(null);
  let start='mv:';
  for(;;){
    const pagina=await st.list({prefix:'mv:',start,limit:500});
    for(const {tipo,t,monete} of pagina.values()){
      const data=Date.parse(t);
      if(!(data>ora-7*86400000 && data<=ora) || !Number.isSafeInteger(monete) || !monete || tipo==='migrazione') continue;
      const fonte=fonti.has(tipo)?tipo:typeof tipo==='string' && tipo.startsWith('spesa:')?'spesa':'altro';
      const voce=perFonte[fonte]??={guadagnate:0,spese:0};
      if(monete>0) voce.guadagnate+=monete;
      else voce.spese-=monete;
    }
    if(pagina.size<500) break;
    start=[...pagina.keys()].at(-1)+'\u0000';
  }
  return Response.json({perFonte},{headers:{'cache-control':'private, no-store'}});
}
