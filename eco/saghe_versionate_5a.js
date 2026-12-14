import {LINGUE_CASI} from './casi_lingue.js';

const testo=v=>typeof v==='string' && v.trim().length>0;
const formati={
  'eredita-del-corvo':{totale:5,raccolta:false},
  'misteri-dicembre':{totale:2,raccolta:true}
};

function episodioValido(e,i,raccolta){
  if(e?.episodio!==i+1 || !Number.isSafeInteger(e.versione) || e.versione<1) return false;
  const capitoli=e.lingue?.it?.capitoli;
  if(!Array.isArray(capitoli) || !capitoli.length) return false;
  return LINGUE_CASI.every(l=>{
    const caso=e.lingue[l];
    return testo(caso?.titolo) && (raccolta ? caso.tipo==='mistero' : !caso.tipo) &&
      Array.isArray(caso.capitoli) && caso.capitoli.length===capitoli.length &&
      caso.capitoli.every(c=>c && typeof c==='object' && !Array.isArray(c));
  });
}

// Una raccolta incompleta non deve aggiornare i primi episodi e saltare gli altri.
export function leggiSaga(id,d,log=console.warn){
  if(!Object.hasOwn(formati,id)) throw Error('Saga sconosciuta');
  const {totale,raccolta}=formati[id];
  if(d?.version===1 && d.id===id && (d.raccolta===undefined ? !raccolta : d.raccolta===raccolta) &&
    LINGUE_CASI.every(l=>testo(d.titolo?.[l])) && Array.isArray(d.episodi) &&
    d.episodi.length===totale && d.episodi.every((e,i)=>episodioValido(e,i,raccolta))) return d;
  log(id+'.json incompatibile');
  return null;
}
