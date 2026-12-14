const lingue = ['it','en','es','fr','de','pt'];
const valido = valore => typeof valore === 'string' && valore.trim().length > 0;

// Il calendario decide gli identificatori. Il catalogo fornisce solo i nomi.
export function leggiNomiTemi(dati, ids, avvisa = console.warn) {
  const nomi = {};
  let errore = dati?.version !== 1;
  for (const lingua of lingue) {
    const traduzioni = {};
    for (const id of ids) {
      const valore = dati?.version === 1 ? dati[lingua]?.[id] : undefined;
      if (valido(valore)) traduzioni[id] = valore;
      else {
        errore = true;
        traduzioni[id] = nomi.it?.[id] ?? 'Daily';
      }
    }
    nomi[lingua] = traduzioni;
  }
  if (errore) avvisa('temi_settimanali_lingue.json incompatibile o incompleto');
  return nomi;
}
