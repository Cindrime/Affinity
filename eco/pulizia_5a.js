import base from './pulizia_5a.json' with {type:'json'};

// Una pagina per transazione. Una configurazione incompleta non autorizza mai la cancellazione.
export async function pulizia(tx,ora,durataSessione,esegui,cursore='',cfg=base) {
  const valida=cfg?.version===1 && Number.isSafeInteger(cfg.minutiInviti) && cfg.minutiInviti>=3 &&
    Number.isSafeInteger(cfg.giorniImpronteSessione) && cfg.giorniImpronteSessione*86400000>=durataSessione;
  const applica=valida && cfg.attiva===true && esegui===true;
  const regole=valida?cfg:base;
  const risultato={applica,inviti:0,impronte:0,prossimo:null};
  const prefisso=cursore.startsWith('s:h:')?'s:h:':'dinv:';
  const elenco=await tx.list({prefix:prefisso,start:cursore||prefisso,limit:51});
  let elaborati=0;
  for (const [k,v] of elenco) {
    if (elaborati++===50) {
      risultato.prossimo=k;
      break;
    }
    if (prefisso==='dinv:' && Array.isArray(v)) {
      const restano=v.filter(x=>!Number.isSafeInteger(x?.t) || x.t<=0 || ora-x.t<regole.minutiInviti*60000);
      risultato.inviti+=v.length-restano.length;
      if (applica && restano.length!==v.length) {
        if (restano.length) await tx.put(k,restano);
        else await tx.delete(k);
      }
    } else if (prefisso==='s:h:' && Number.isSafeInteger(v?.at) && v.at>0 &&
        ora-v.at>=Math.max(durataSessione,regole.giorniImpronteSessione*86400000)) {
      risultato.impronte++;
      if (applica) await tx.delete(k);
    }
  }
  if (!risultato.prossimo && prefisso==='dinv:') risultato.prossimo='s:h:';
  return risultato;
}
