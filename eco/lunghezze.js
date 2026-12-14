import dati from './lunghezze.json' with {type:'json'};
import {leggiRegolaApi} from './regole_api_5a.js';
const schema=leggiRegolaApi('lunghezze',dati);

// conta i caratteri come li conta l'app (Flutter maxLength): un'emoji vale 1
const seg=new Intl.Segmenter('it',{granularity:'grapheme'});
const lettere=v=>v.length<=1?v.length:[...seg.segment(v)].length;
export function controllaLunghezze(rotta,corpo){
  if (!Object.hasOwn(schema.rotte,rotta)) return null;
  for (const [campo,massimo] of Object.entries(schema.rotte[rotta])){
    const v=corpo?.[campo];
    if (v==null) continue;
    if (typeof v!=='string') return {errore:'testo_non_valido',campo};
    if (lettere(v)>massimo) return {errore:'testo_troppo_lungo',campo,massimo};
  }
  return null;
}
