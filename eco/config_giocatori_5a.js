import saluto from './bentornato.json' with {type:'json'};
import orario from './silenzio.json' with {type:'json'};

export const soglia=n=>Number.isSafeInteger(n)&&n>=1&&n<=365;

export function leggiConfigGiocatori(nome,d,log=console.warn){
  if(d?.version===1 && typeof d.attivo==='boolean'){
    if(nome==='bentornato' && soglia(d.giorni) &&
      ['it','en','fr','es','de','pt-BR'].every(l=>typeof d.testi?.[l]==='string' && d.testi[l].trim())) return d;
    // La fascia v1 è anche quella dichiarata nel pannello.
    if(nome==='silenzio' && d.dalle===8 && d.alle===22) return d;
  }
  log(nome+'.json incompatibile');
  return null;
}

export const base_bentornato=leggiConfigGiocatori('bentornato',saluto);
export const base_silenzio=leggiConfigGiocatori('silenzio',orario);
