import schema from './lunghezze.json' with {type:'json'};

// Stessa unità UTF-16 usata da String.slice nel salvataggio e da Dart.
// Il rifiuto avviene prima del taglio, anche per una coppia surrogata.
export function controllaLunghezze(rotta,corpo){
  if (!Object.hasOwn(schema.rotte,rotta)) return null;
  for (const [campo,massimo] of Object.entries(schema.rotte[rotta])){
    const v=corpo?.[campo];
    if (v==null) continue;
    if (typeof v!=='string') return {errore:'testo_non_valido',campo};
    if (v.length>massimo) return {errore:'testo_troppo_lungo',campo,massimo};
  }
  return null;
}
