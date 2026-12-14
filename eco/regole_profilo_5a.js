// Valori v1 indipendenti dal file letto. Il ripiego non autorizza cancellazioni.
const nomi={
  version:1,massimo:24,
  vietate:{
    it:['stronzo','cazzo'],en:['fuck','shit'],es:['mierda','puto'],
    fr:['connard','putain'],de:['arschloch','scheisse'],'pt-BR':['porra','caralho']
  }
};
const anteprima={version:1,attiva:false,minutiInviti:3,giorniImpronteSessione:30};

export function leggiNomi(d,avvisa=console.warn){
  const liste=d?.vietate;
  if(d?.version===1 && Number.isSafeInteger(d.massimo) && d.massimo>=1 && d.massimo<=24 &&
     liste && Object.keys(liste).length===6 && Object.keys(nomi.vietate).every(l=>{
       const parole=liste[l];
       return Array.isArray(parole) && parole.length>0 &&
         parole.every(p=>typeof p==='string' && /^\p{L}+$/u.test(p) &&
           p===p.toLowerCase().replaceAll('ß','ss').normalize('NFD').replace(/\p{M}/gu,''));
     })) return d;
  avvisa('nomi6.json incompatibile');
  return nomi;
}

export function leggiPulizia(d,avvisa=console.warn){
  if(d?.version===1 && typeof d.attiva==='boolean' &&
     Number.isSafeInteger(d.minutiInviti) && d.minutiInviti>=3 && Number.isSafeInteger(d.minutiInviti*60000) &&
     Number.isSafeInteger(d.giorniImpronteSessione) && d.giorniImpronteSessione>=1 &&
     Number.isSafeInteger(d.giorniImpronteSessione*86400000)) return d;
  avvisa('pulizia_5a.json incompatibile');
  return anteprima;
}
