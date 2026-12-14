import scritture from './limiti_scritture.json' with {type:'json'};
import recupero from './tentativi_recupero.json' with {type:'json'};

export const campi=['pareri','segnalazioni','amicizie','inviti'];
export const validaScritture=c=>c?.version===1 && typeof c.attivo==='boolean' &&
  campi.every(k=>Number.isInteger(c[k]) && c[k]>=1 && c[k]<=100);
export function validaRecupero(v) {
  return v?.version===1 && typeof v.attivo==='boolean' && Number.isInteger(v.massimo) &&
    v.massimo>=1 && v.massimo<=50 && Number.isInteger(v.secondi) && v.secondi>=1 && v.secondi<=900;
}

function carica(nome,dati,valida){
  if(valida(dati)) return dati;
  console.warn(nome+'.json incompatibile');
  return null;
}

export const base_limiti_scritture=carica('limiti_scritture',scritture,validaScritture);
export const base_tentativi_recupero=carica('tentativi_recupero',recupero,validaRecupero);
