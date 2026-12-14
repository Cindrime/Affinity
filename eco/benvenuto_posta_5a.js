import originale from './benvenuto_posta_5a.json' with {type:'json'};
import {leggiCatalogo} from './formati_lotti_56_5a.js';
const base = leggiCatalogo('benvenuto_posta_5a',originale);

export async function benvenuto(st,id,ora) {
  if(!base) return;
  await st.transaction(async tx=>{
    const u=await tx.get('u:'+id);
    if(!u || (await tx.get('cfg:benvenuto-posta:v1'))?.attivo===false) return;
    const k='badge6:'+id, stato=await tx.get(k) || {};
    if(stato.benvenutoInviato) return;
    const posta=await tx.get('r:'+id) || [];
    if(posta.length>=50) return;
    const lingua=u.lingua==='pt'?'pt-BR':u.lingua;
    const messaggio=Object.hasOwn(base.benvenuto,lingua)?base.benvenuto[lingua]:base.benvenuto.it;
    posta.push({id:'benvenuto-v1',quando:new Date(ora).toISOString(),messaggio,
      monete:0,punti:0,gettoni:0,scudi:0,oggetto:''});
    await tx.put('r:'+id,posta);
    await tx.put(k,{...stato,benvenutoInviato:true});
  });
}
