// Parole che il gioco non conosce (es. «rucola», 13/12/2026), uguali in tutte le 6 lingue.
// Uso:
//   node parole_nuove.mjs mancanti <comuni.jsonl> <pacchetto-nuove.json> <traduzioni.json> > mancanti.json
//       parole comuni elencate da Mira (mira_parole.py comuni), parole proposte da Mira per le soluzioni e
//       traduzioni delle parole giudicate che NON sono nel vocabolario della lingua → {it:[...], en:[...], ...}
//   node parole_nuove.mjs coppie <vicine.jsonl> <punteggi.jsonl> > candidati_nuove.json
//       coppie (soluzione, parola nuova italiana) da far giudicare a Mira: dove l'equivalente della parola nuova
//       (o la parola stessa, se la propone una traduzione) ha già un punteggio di Mira ≥ 20 per quella soluzione
//   node parole_nuove.mjs italiane <vicine.jsonl> > mancanti_it2.json
//       traduzioni italiane delle parole nuove straniere che mancano anche in italiano e non hanno ancora un equivalente
import { readFileSync } from 'node:fs';
const A = new URL('../../', import.meta.url).pathname;
const LINGUE = ['it', 'en', 'es', 'pt', 'fr', 'de'];
const P = [0.542, 0.385, 0.010, 0.063];
const pulisci = (x) => String(x || '').toLowerCase().normalize('NFC').replace(/[’`]/g, "'").replace(/\s+/g, ' ').trim();
const valida = (x) => /^[a-zàâäçéèêëíìîïñóòôöúùûüœß'-]{3,30}$/.test(x) && !/^['-]|['-]$/.test(x);
export function vocabolari() {
  const dati = A + 'apps/gioco/assets/dati/';
  const v = { it: new Set([...readFileSync(dati + 'vocabolario.txt', 'utf8').split('\n'), ...JSON.parse(readFileSync(A + 'data/affinita/extra.json'))]) };
  for (const l of LINGUE.slice(1)) v[l] = new Set(readFileSync(A + 'data/motore/' + l + '/vocabolario.txt', 'utf8').split('\n'));
  return v;
}
const righe = (f) => readFileSync(f, 'utf8').split('\n').filter((r) => r.trim()).map((r) => JSON.parse(r));
// prima alternativa che il gioco conosce (non la parola stessa)
export function equivalente(voc, w, alt) { for (const a of alt || []) { const x = pulisci(a); if (x !== w && voc.has(x)) return x; } return null; }

const [cmd, ...arg] = process.argv.slice(2);
if (cmd === 'mancanti') {
  const voc = vocabolari();
  const [fComuni, fPacchetto, fTrad] = arg;
  const m = Object.fromEntries(LINGUE.map((l) => [l, new Set()]));
  const conti = Object.fromEntries(LINGUE.map((l) => [l, { comuni: 0, comuniMancanti: 0 }]));
  for (const d of righe(fComuni)) for (const w0 of d.p) {
    const w = pulisci(w0); if (!valida(w)) continue;
    conti[d.l].comuni++; if (!voc[d.l].has(w)) { conti[d.l].comuniMancanti++; m[d.l].add(w); }
  }
  // parole proposte da Mira per le soluzioni (fase 1) fuori dal vocabolario italiano
  const pac = JSON.parse(readFileSync(fPacchetto, 'utf8'));
  let generate = 0;
  for (const ws of Object.values(pac.nuove || {})) for (const w of Object.keys(ws)) if (!voc.it.has(w) && valida(w)) { m.it.add(w); generate++; }
  // traduzioni delle parole giudicate che la lingua non ha
  const T = JSON.parse(readFileSync(fTrad, 'utf8'));
  const trad = {};
  for (const l of LINGUE.slice(1)) { trad[l] = 0; for (const f0 of Object.values(T[l] || {})) { const f = pulisci(f0); if (valida(f) && !voc[l].has(f)) { m[l].add(f); trad[l]++; } } }
  process.stderr.write(JSON.stringify({ conti, generateItaliane: generate, traduzioniMancanti: trad, totale: Object.fromEntries(LINGUE.map((l) => [l, m[l].size])) }) + '\n');
  process.stdout.write(JSON.stringify(Object.fromEntries(LINGUE.map((l) => [l, [...m[l]].sort()]))));
} else if (cmd === 'italiane') {
  const voc = vocabolari();
  const vic = righe(arg[0]);
  const gia = new Set(vic.filter((d) => d.l === 'it').map((d) => d.w));
  const it = new Set();
  for (const d of vic) { const x = pulisci(d.it); if (d.l !== 'it' && d.valida !== false && valida(x) && !voc.it.has(x) && !gia.has(x)) it.add(x); }
  process.stdout.write(JSON.stringify({ it: [...it].sort() }));
} else if (cmd === 'coppie') {
  const voc = vocabolari();
  const [fVicine, fPunteggi] = arg;
  const vic = righe(fVicine);
  const eqIt = new Map(); // parola nuova italiana → equivalente italiano
  for (const d of vic) if (d.l === 'it' && d.valida !== false) { const e = equivalente(voc.it, d.w, d.alt); if (e) eqIt.set(d.w, e); }
  // parole nuove italiane che servono: quelle con equivalente + traduzioni italiane delle straniere nuove
  // (le traduzioni italiane delle straniere nuove entrano qui dopo il secondo giro di «vicine» sul comando «italiane»)
  const servono = eqIt;
  const punti = new Map(); // soluzione → Map(parola → punteggio)
  for (const d of righe(fPunteggi)) {
    const v = d.v ?? d.c.reduce((a, c, i) => a + c * P[i], 0);
    if (!punti.has(d.s)) punti.set(d.s, new Map()); punti.get(d.s).set(d.w, v);
  }
  const out = {}; let n = 0;
  for (const [s, r] of punti) {
    for (const [w, e] of servono) {
      if (r.has(w)) continue; // già giudicata (proposta da Mira per questa soluzione)
      if ((r.get(e) ?? 0) >= 20 || e === s) { (out[s] ||= []).push(w); n++; }
    }
  }
  process.stderr.write(`parole nuove italiane con equivalente: ${eqIt.size}; coppie da giudicare: ${n} su ${Object.keys(out).length} soluzioni\n`);
  process.stdout.write(JSON.stringify(out));
}
