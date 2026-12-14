import indice from '../apps/gioco/assets/dati/versioni_cataloghi.json' with {type:'json'};
import formati from './formati_contenuti_5a.json' with {type:'json'};

const mappa=v=>v!==null && typeof v==='object' && !Array.isArray(v);
const testo=v=>typeof v==='string' && v.trim().length>0;
const testi=v=>Array.isArray(v) && v.length>0 && v.every(testo);
const versione=(d,nome)=>d?.version===1 && d.file?.[nome]?.version===1;
const lingue=['en','es','pt','fr','de'];

// Senza portata il server considera un enigma internazionale. Conserva le esclusioni v1.
const soloItaliano=['enc-G034','enc-G036','enc-G037','gen-6bbd10b20356c72cd153','gen-e0624690bcb354150812'];

function valida(r){
  if(!mappa(r) || !['internazionale','it',...lingue].includes(r.portata) ||
     !Object.keys(r).every(k=>['lingue','portata','motivoPortata'].includes(k))) return false;
  return lingue.every(l=>{
    const t=r.lingue?.[l];
    return testi(t?.accettate) && testi(t.indizi) && t.indizi.length===5 &&
      (t.spiegazioni===undefined || (testi(t.spiegazioni) && t.spiegazioni.length===5));
  });
}

export function leggiTraduzioni(d,registro=indice,log=console.warn){
  const risultato=Object.create(null);
  let errore=false;
  if(versione(registro,'enigmi_lingue.json') && mappa(d) && Object.keys(d).length){
    for(const [id,r] of Object.entries(d)){
      if(valida(r)) risultato[id]=r;
      else {
        errore=true;
        risultato[id]={portata:'it'};
      }
    }
  }else errore=true;
  for(const id of soloItaliano){
    if(!risultato[id]){
      risultato[id]={portata:'it'};
      errore=true;
    }
  }
  if(errore) log('enigmi_lingue.json incompatibile');
  return risultato;
}

export function leggiRelazioni(d,registro=formati,log=console.warn){
  if(versione(registro,'relazioni.json') && mappa(d) && Object.keys(d).length &&
    Object.values(d).every(r=>mappa(r) && Object.keys(r).every(k=>
      testo(k) && Number.isInteger(r[k]) && r[k]>=0 && r[k]<=100))) return d;
  log('relazioni.json incompatibile');
  return {};
}
