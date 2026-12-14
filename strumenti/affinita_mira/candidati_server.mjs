// Candidati per i punteggi di Mira sulle soluzioni degli enigmi del SERVER mai giudicate (14/12/2026).
// Stessa regola di candidati_catalogo.mjs con N4=150 TOT=300 (come candidati_300.json): prime 150 parole del
// modello a 4 pesi + prime per vettori fino a 300, solo parole comuni; le forme esatte dell'enigma non si chiedono.
// Le soluzioni fuori dal vocabolario partono vuote: le 40 parole che Mira elenca da sola (mira_catalogo.py) le riempiono.
// Uso: ELENCO=server_enigmi.json node strumenti/affinita_mira/candidati_server.mjs  → candidati_server.json
//   ELENCO = [{ id, parola, forme }] (GET /api/enigmi?tutti=1 col token del pod, stato «ok»)
import { readFileSync, writeFileSync } from 'node:fs';
const A = new URL('../../', import.meta.url).pathname;
const { rigaPercentuali } = await import(A + 'eco/affinita.js');
const { caricaModello, evidenze } = await import(A + 'strumenti/affinita_4pesi/dati.mjs');
const m = caricaModello();
const giudicate = new Set(Object.keys(JSON.parse(readFileSync(A + 'strumenti/affinita_mira/candidati_300.json'))));
const esatte = new Map();
for (const e of JSON.parse(readFileSync(process.env.ELENCO, 'utf8'))) {
  const p = String(e.parola || '').trim().toLowerCase();
  if (!p || giudicate.has(p)) continue;
  const s = esatte.get(p) || new Set([p]); for (const f of e.forme || []) s.add(String(f).toLowerCase()); esatte.set(p, s);
}
const parole = []; for (const [w, i] of m.indice) parole[i] = w;
const LIM = 30000, N4 = +(process.env.N4 || 150), TOT = +(process.env.TOT || 300);
const ok = i => i < LIM && /^[a-zà-ù]{3,}$/.test(parole[i]);
const out = {}; let fuori = 0;
for (const [s, no] of [...esatte].sort((a, b) => a[0] < b[0] ? -1 : 1)) {
  if (!m.indice.has(s)) { out[s] = []; fuori++; continue; }
  const t = m.indice.get(s);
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
writeFileSync(process.env.USCITA || 'candidati_server.json', JSON.stringify(out));
console.log(`${Object.keys(out).length} soluzioni del server mai giudicate (${fuori} fuori vocabolario, solo parole di Mira), ` +
  `${Object.values(out).reduce((a, x) => a + x.length, 0)} coppie (senza le 40 parole che aggiunge Mira).`);
