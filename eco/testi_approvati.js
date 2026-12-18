import revisioni from './testi_approvati.json' with { type: 'json' };

const lingue = ['it', 'en', 'fr', 'de', 'es', 'pt'];

// Impronta di confronto dei soli testi, indipendente dall'ordine delle chiavi.
// Una modifica successiva dell'admin ha precedenza su questa revisione.
export function improntaTesti(v) {
  const parti = lingue.map(l => {
    const x = v.lingue?.[l];
    return x && [x.accettate, x.indizi, x.spiegazioni];
  });
  const s = JSON.stringify([v.parola, v.forme, v.indizi, v.spiegazioni, parti]);
  let h = 2166136261;
  for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619);
  return s.length + '-' + (h >>> 0).toString(16);
}

// Vista per i giocatori. Nessuna scrittura sul catalogo o sulla coda delle traduzioni.
export function testoGioco(v) {
  if (v?.stato !== 'ok') return v;
  const r = revisioni[v.id];
  if (!r || r.originale !== improntaTesti(v)) return v;
  const {it} = r.lingue;
  const x = {...v, parola:r.parola, forme:it.accettate, indizi:it.indizi,
    spiegazioni:it.spiegazioni, lingue:r.lingue};
  if (r.categoria && v.categoria === r.categoria.prima && v.sottocategoria === r.categoria.sottoPrima) {
    x.categoria = r.categoria.dopo;
    x.sottocategoria = r.categoria.sottoDopo;
    delete x.catPerche;
  }
  if (v.accepted_answers) x.accepted_answers = Object.fromEntries(lingue.map(l => [l, x.lingue[l].accettate]));
  delete x.traduzioneFallita;
  return x;
}
