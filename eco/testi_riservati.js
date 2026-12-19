import archivio from './revisione_catalogo.json' with {type:'json'};
import testi from './testi_riservati.json' with {type:'json'};
import admin from './testi_riservati_admin.json' with {type:'json'};

const fonti = new Map(archivio.map(r => [r.id, r]));

// Solo per i contenuti già autorizzati dal gestore di espansioni o tornei.
// Nessuna scrittura sugli acquisti, sulle copie salvate o sulle decisioni admin.
export function testoRiservato(v) {
  if (v?.stato !== 'ok') return v;
  const fonte = admin[v.id] ? {indizi:admin[v.id].originali} : fonti.get(v.id);
  const r = admin[v.id] ?? testi[v.id];
  if (!fonte || !r || r.parola !== v.parola ||
      JSON.stringify(fonte.indizi) !== JSON.stringify(v.indizi)) return v;
  const lingue = {...v.lingue};
  for (const [l,x] of Object.entries(r.lingue)) {
    const corrente = lingue[l];
    if (l === 'it' && JSON.stringify(corrente?.indizi) === JSON.stringify(fonte.indizi)) {
      lingue.it = {...corrente, indizi:x.indizi,
        accettate:corrente.accettate?.length ? corrente.accettate : x.accettate,
        spiegazioni:corrente.spiegazioni?.length ? corrente.spiegazioni : x.spiegazioni};
    }
    else if (!corrente?.indizi?.length && !corrente?.accettate?.length) lingue[l] = x;
    else if (!corrente.spiegazioni?.length && JSON.stringify(corrente.indizi) === JSON.stringify(x.indizi))
      lingue[l] = {...corrente, spiegazioni:x.spiegazioni};
  }
  const it = r.lingue.it;
  return {...v, indizi:it.indizi, lingue, forme:v.forme?.length ? v.forme : it.accettate,
    spiegazioni:v.spiegazioni?.length ? v.spiegazioni : it.spiegazioni};
}
