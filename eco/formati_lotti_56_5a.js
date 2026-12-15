const lingue = ['it','en','es','fr','de','pt-BR'];
const testo = x => typeof x === 'string' && x.trim().length > 0;
const tradotto = x => lingue.every(l => testo(x?.[l]));
const sei = x => Array.isArray(x) && x.length === lingue.length && x.every(testo);

function sfide(d) {
  if (!sei(d.lingue) || !lingue.every((l,i)=>d.lingue[i]===l) || !sei(d.istruzioni) ||
      !Array.isArray(d.parole) || d.parole.length !== 60) return false;
  const usate = lingue.map(()=>new Set());
  for (const riga of d.parole) {
    if (!sei(riga)) return false;
    for (const [i,parola] of riga.entries()) {
      const soluzione = parola.toLowerCase();
      // La risposta viene normalizzata e la prima lettera resta ferma.
      if (soluzione !== soluzione.trim().normalize('NFC') || soluzione.length > 64 ||
          new Set([...soluzione].slice(1)).size < 2 || usate[i].has(soluzione)) return false;
      usate[i].add(soluzione);
    }
  }
  return true;
}

const regole = {
  benvenuto_posta_5a: d => tradotto(d.benvenuto),
  serie_rischio_5a: d => tradotto(d.testi) && Number.isInteger(d.oraRoma) && d.oraRoma>=0 && d.oraRoma<24,
  sfide_giorno_5a: sfide
};

export function leggiCatalogo(nome,dati,avvisa=console.warn) {
  if (!Object.hasOwn(regole,nome)) throw Error('Catalogo sconosciuto');
  if (dati?.version===1 && regole[nome](dati)) return dati;
  avvisa(nome+'.json incompatibile');
  return null;
}
