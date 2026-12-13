// Candidati per i punteggi di Mira su TUTTO il catalogo (13/12/2026).
// Per ogni soluzione dell'archivio (stesse parole di strumenti/prepara_percentuali.mjs) e delle 20 della prova:
//   prime 80 parole per modello a 4 pesi + prime per vettori fino a 130 (solo parole comuni, ≤ 30.000ª).
// Sul pod mira_catalogo.py aggiunge le 40 parole che Mira stessa pensa legate alla soluzione
// (così entrano anche le coppie senza dati, come pino/resina o albero/radice).
// Le forme esatte della soluzione (forme dell'enigma, 100% nel gioco) non si chiedono.
// Uscita: candidati_catalogo.json { soluzione: [parole] }  —  node strumenti/affinita_mira/candidati_catalogo.mjs
import { readFileSync, writeFileSync } from 'node:fs';
const A = new URL('../../', import.meta.url).pathname;
const { rigaPercentuali } = await import(A + 'eco/affinita.js');
const { caricaModello, evidenze } = await import(A + 'strumenti/affinita_4pesi/dati.mjs');
const m = caricaModello();
const cat = JSON.parse(readFileSync(A + 'apps/gioco/assets/dati/enigmi.json'));
const rev = JSON.parse(readFileSync(A + 'eco/revisione_catalogo.json'));
const voci = [...cat.enigmi, ...cat.classicaExtra, ...rev.filter(r => r.indizi)];
const esatte = new Map();
for (const e of voci) { const s = esatte.get(e.parola) || new Set([e.parola]); for (const f of e.forme || []) s.add(f); esatte.set(e.parola, s); }
const parole = []; for (const [w, i] of m.indice) parole[i] = w;
const LIM = 30000, N4 = +(process.env.N4 || 80), TOT = +(process.env.TOT || 130);
const ok = i => i < LIM && /^[a-zà-ù]{3,}$/.test(parole[i]);
const out = {};
// + le 20 soluzioni della prova (strumenti/affinita_4pesi/soluzioni20.json): 7 non sono nel catalogo
for (const p of Object.keys(JSON.parse(readFileSync(A + 'strumenti/affinita_4pesi/soluzioni20.json')))) if (!esatte.has(p)) esatte.set(p, new Set([p]));
const sol = [...esatte.keys()].filter(s => m.indice.has(s)).sort();
for (const s of sol) {
  const t = m.indice.get(s), no = esatte.get(s);
  const r4 = rigaPercentuali(m, s, evidenze(m, s), { quattro: [54.2, 38.5, 1, 6.3] });
  const { norme, vettori, dimensioni: d } = m;
  const cos = new Float64Array(LIM);
  for (let i = 0; i < LIM; i++) { if (i === t || !norme[i]) { cos[i] = -2; continue; } let x = 0; for (let k = 0; k < d; k++) x += vettori[i*d+k]*vettori[t*d+k]; cos[i] = x/(norme[i]*norme[t]); }
  const idx = [...Array(LIM).keys()].filter(i => i !== t && ok(i) && !no.has(parole[i]));
  const set = new Set();
  for (const i of [...idx].sort((a, b) => r4[b] - r4[a]).slice(0, N4)) set.add(parole[i]);
  for (const i of [...idx].sort((a, b) => cos[b] - cos[a])) { if (set.size >= TOT) break; set.add(parole[i]); }
  out[s] = [...set];
}
writeFileSync(new URL(process.env.USCITA || 'candidati_catalogo.json', import.meta.url), JSON.stringify(out));
const n = Object.values(out).reduce((a, x) => a + x.length, 0);
console.log(sol.length + ' soluzioni, ' + n + ' coppie (senza le 40 parole che aggiunge Mira).');
