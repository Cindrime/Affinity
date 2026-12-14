const mappa = v => v !== null && typeof v === 'object' && !Array.isArray(v);
const testo = v => typeof v === 'string' && v.trim().length > 0;

// Verificare tutte le piste prima di inserirne una nelle relazioni.
export function legamiEditoriali(dati) {
  if (!mappa(dati) || dati.version !== 1 ||
      (Object.hasOwn(dati,'versione') && dati.versione !== 1)) {
    throw new Error('Versione dei legami editoriali non supportata');
  }
  const {relazioni, pisteSolo, vicinanzeSolo} = dati;
  if (![relazioni,pisteSolo,vicinanzeSolo].every(mappa)) {
    throw new Error('Tabelle editoriali non valide');
  }
  for (const tabella of [relazioni,pisteSolo]) {
    for (const [parola,righe] of Object.entries(tabella)) {
      if (!testo(parola) || !mappa(righe)) throw new Error('Gruppo editoriale non valido');
      for (const [altra,tipo] of Object.entries(righe)) {
        if (!testo(altra) || !testo(tipo)) throw new Error('Relazione non valida');
        if (tabella === pisteSolo) {
          const nota = vicinanzeSolo[parola]?.[altra];
          if (!Object.hasOwn(relazioni,parola) || !Array.isArray(nota) ||
              nota.length !== 5 || !testo(nota[4])) {
            throw new Error('Pista senza relazione o nota editoriale');
          }
        }
      }
    }
  }
  return dati;
}
