// Dai punteggi di Mira al file che il server usa: data/affinita/mira.json.gz (13/12/2026).
// Uso: node strumenti/affinita_mira/applica.mjs <punteggi.jsonl | punteggi_mira_20.json> [verifica.jsonl] [--uscita file]
//
// Regole (decise il 13/12, spiegate in LEGGIMI.md):
//   - punteggio = 0,542·C + 0,385·R + 0,010·K + 0,063·F (pesi del documento «Motore di affinità»)
//   - coppie che Mira stessa, richiesta a parte, dice senza legame di significato (verifica.jsonl: «no»)
//     → 5% (es. montagna/forchetta, calcio/calzino: somiglianza di suono, non di senso)
//   - forme della soluzione che il gioco non conta come esatte (plurali.json) → 99%, subito sotto il 100%
//   - singolare e plurale della stessa parola prendono lo stesso punteggio (il più alto dei due);
//     se Mira ne ha giudicato uno solo, l'altro lo eredita
//   - forme esatte dell'enigma (100% nel gioco) e parole fuori dal vocabolario: escluse
//   - le parole che Mira non ha giudicato restano col punteggio del modello di base (non sono nel file)
import { readFileSync, writeFileSync } from 'node:fs';
import { gzipSync } from 'node:zlib';
import { crc32 } from '../archivio_affinita.mjs';
const A = new URL('../../', import.meta.url).pathname;
const arg = process.argv.slice(2);
const iu = arg.indexOf('--uscita');
const uscita = iu >= 0 ? arg.splice(iu, 2)[1] : A + 'data/affinita/mira.json.gz';
const [filePunteggi, fileVerifica] = arg;
const P = [0.542, 0.385, 0.010, 0.063];
const punti = new Map(); // s -> Map(w -> punteggio 0-100)
const metti = (s, w, v) => { if (!punti.has(s)) punti.set(s, new Map()); punti.get(s).set(w, v); };
const testo = readFileSync(filePunteggi, 'utf8');
if (filePunteggi.endsWith('.json')) {
  for (const [s, x] of Object.entries(JSON.parse(testo))) for (const [w, v] of Object.entries(x)) metti(s, w, v);
} else {
  for (const r of testo.split('\n')) if (r.trim()) { const d = JSON.parse(r); metti(d.s, d.w, d.v ?? d.c.reduce((a, c, i) => a + c * P[i], 0)); }
}
const no = new Set();
if (fileVerifica) for (const r of readFileSync(fileVerifica, 'utf8').split('\n')) if (r.trim()) { const d = JSON.parse(r); if (!d.si) no.add(d.s + '\t' + d.w); }

const dati = A + 'apps/gioco/assets/dati/';
const vocabolario = new Set([...readFileSync(dati + 'vocabolario.txt', 'utf8').split('\n'), ...JSON.parse(readFileSync(A + 'data/affinita/extra.json'))]);
const firma = JSON.parse(readFileSync(A + 'data/affinita/versione.json')).firma;
const plurali = new Map();
for (const [a, b] of JSON.parse(readFileSync(dati + 'plurali.json'))) { plurali.set(a, b); plurali.set(b, a); }
const cat = JSON.parse(readFileSync(dati + 'enigmi.json'));
const rev = JSON.parse(readFileSync(A + 'eco/revisione_catalogo.json'));
const esatte = new Map();
for (const e of [...cat.enigmi, ...cat.classicaExtra, ...rev.filter(r => r.indizi)]) {
  const s = esatte.get(e.parola) || new Set([e.parola]); for (const f of e.forme || []) s.add(f); esatte.set(e.parola, s);
}
const conti = { coppie: 0, verificateNo: 0, formeSoluzione: 0, ereditate: 0, fuori: 0, esatte: 0 };
const soluzioni = {};
for (const [s, m] of [...punti].sort((a, b) => a[0] < b[0] ? -1 : 1)) {
  if (!vocabolario.has(s)) continue;
  const ex = esatte.get(s) || new Set([s]);
  const formeS = new Set([plurali.get(s)].filter(Boolean));
  const r = new Map();
  for (let [w, v] of m) {
    if (ex.has(w)) { conti.esatte++; continue; }
    if (!vocabolario.has(w)) { conti.fuori++; continue; }
    if (no.has(s + '\t' + w)) { v = 5; conti.verificateNo++; }
    r.set(w, v);
  }
  // singolare/plurale coerenti (non per le coppie dette «no»)
  for (const [w, v] of [...r]) {
    const g = plurali.get(w);
    if (!g || ex.has(g) || !vocabolario.has(g) || no.has(s + '\t' + w) || no.has(s + '\t' + g)) continue;
    if (!r.has(g)) conti.ereditate++;
    const top = Math.max(v, r.get(g) ?? 0);
    r.set(w, top); r.set(g, top);
  }
  for (const f of formeS) if (!ex.has(f) && vocabolario.has(f)) { r.set(f, 99); conti.formeSoluzione++; }
  const o = {};
  for (const [w, v] of [...r].sort((a, b) => b[1] - a[1])) o[w] = Math.min(9999, Math.max(0, Math.round(v * 100)));
  soluzioni[s] = o; conti.coppie += r.size;
}
const corpo = JSON.stringify({ firma, soluzioni });
const file = { formato: 1, versione: crc32(Buffer.from(corpo)), firma, nota: 'Punteggi di affinità dati da Mira (centesimi di punto), sopra il modello di base. Vedi strumenti/affinita_mira/LEGGIMI.md.', soluzioni };
writeFileSync(uscita, gzipSync(JSON.stringify(file), { level: 9 }));
console.log(`${Object.keys(soluzioni).length} soluzioni, ${conti.coppie} coppie, versione ${file.versione}. ` +
  `Verificate «no» (abbassate al 5%): ${conti.verificateNo}; forme della soluzione al 99%: ${conti.formeSoluzione}; ` +
  `forme ereditate: ${conti.ereditate}; tolte perché forme esatte: ${conti.esatte}; fuori vocabolario: ${conti.fuori}.`);
