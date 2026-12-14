import originale from './serie_rischio_5a.json' with {type:'json'};
import {leggiCatalogo} from './formati_lotti_56_5a.js';
const base = leggiCatalogo('serie_rischio_5a',originale);
const data=new Intl.DateTimeFormat('sv-SE',{timeZone:'Europe/Rome'});
const ore=new Intl.DateTimeFormat('en-GB',{timeZone:'Europe/Rome',hour:'2-digit',hourCycle:'h23'});

export async function serieRischio(st,id,ora) {
  if(!base || Number(ore.format(ora))<base.oraRoma) return;
  const oggi=data.format(ora);
  const ieri=new Date(Date.parse(oggi)-86400000).toISOString().slice(0,10);
  await st.transaction(async tx=>{
    if((await tx.get('cfg:serie-rischio:v1'))?.attivo===false) return;
    const n=(await tx.get('d:'+id))?.dati?.nativa;
    if(!Number.isSafeInteger(n?.serie) || n.serie<=0 || n.ultimaDaily!==ieri ||
        Object.hasOwn(n.giorniDaily??{},oggi)) return;
    const k='badge6:'+id, stato=await tx.get(k) || {};
    if(stato.avvisoSerie===oggi) return;
    const u=await tx.get('u:'+id), posta=await tx.get('r:'+id) || [];
    if(!u || posta.length>=50) return;
    const l=u.lingua==='pt'?'pt-BR':u.lingua;
    const messaggio=Object.hasOwn(base.testi,l)?base.testi[l]:base.testi.it;
    posta.push({id:'serie-'+oggi,quando:new Date(ora).toISOString(),messaggio,
      monete:0,punti:0,gettoni:0,scudi:0,oggetto:''});
    await tx.put('r:'+id,posta);
    await tx.put(k,{...stato,avvisoSerie:oggi});
  });
}
