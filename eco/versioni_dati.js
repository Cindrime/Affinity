import indice from './versioni_dati.json' with {type:'json'};

// Gli indici per parola e le liste non accettano una proprietà in più.
// La versione del loro formato è nel registro, accanto ai cataloghi.
export function leggiDati(nome, dati, ripiego, registro=indice, log=console.warn) {
  const formato = registro?.file?.[nome];
  const versione = formato?.esterno === true ? formato.version : dati?.version;
  const forma = Array.isArray(ripiego) ? Array.isArray(dati)
    : dati && typeof dati === 'object' && !Array.isArray(dati);
  if (registro?.version === 1 && formato?.version === 1 && versione === 1 && forma) return dati;
  log('Formato JSON assente o incompatibile',nome);
  return ripiego;
}
