// Confronto delle percentuali italiane prima/dopo i vettori nuovi.
//   node confronta.mjs CARTELLA_VECCHIA CARTELLA_NUOVA > confronto.md
// Ogni cartella ha vocabolario.txt e affinita.bin (come apps/gioco/assets/dati).
import { readFileSync } from 'node:fs';
import { gunzipSync } from 'node:zlib';
function carica(dir) {
  const voc = readFileSync(dir + '/vocabolario.txt', 'utf8').split('\n');
  const a = readFileSync(dir + '/affinita.bin');
  const n = a.readUInt32LE(0), h = JSON.parse(a.subarray(4, 4 + n).toString());
  const parole = [...voc, ...h.extra];
  const righe = {};
  for (const [p, [off, len]] of Object.entries(h.righe)) {
    const z = gunzipSync(a.subarray(4 + n + off, 4 + n + off + len));
    righe[p] = new Uint16Array(z.buffer, z.byteOffset, z.length / 2);
  }
  return { parole, righe, indice: new Map(parole.map((w, i) => [w, i])) };
}
const V = carica(process.argv[2]), N = carica(process.argv[3]);
const top = (M, p, k = 20) => [...M.righe[p].entries()].filter(([i]) => M.parole[i] && M.parole[i] !== p)
  .sort((a, b) => b[1] - a[1]).slice(0, k).map(([i, v]) => [M.parole[i], v / 100]);
const soluzioni = Object.keys(V.righe).filter((p) => N.righe[p]).sort();
let somma = 0, deboli = [], diffTot = 0, diffN = 0, grandi = 0;
const righe = [];
for (const p of soluzioni) {
  const a = top(V, p), b = top(N, p);
  const sa = new Set(a.map((x) => x[0])), comuni = b.filter((x) => sa.has(x[0])).length;
  somma += comuni / 20;
  if (comuni < 10) deboli.push(p);
  for (const [w, v] of a) {
    const j = N.indice.get(w); if (j === undefined) continue;
    const d = Math.abs(N.righe[p][j] / 100 - v); diffTot += d; diffN++; if (d >= 5) grandi++;
  }
  righe.push([p, a, b, comuni]);
}
const out = [];
out.push('# Confronto percentuali italiane: vettori vecchi (cc.it, CC BY-SA) e nuovi (Leipzig, CC BY)\n');
out.push(`- Soluzioni confrontate: ${soluzioni.length} (vecchie ${Object.keys(V.righe).length}, nuove ${Object.keys(N.righe).length})`);
out.push(`- Parole del vocabolario: vecchio ${V.parole.length}, nuovo ${N.parole.length}`);
out.push(`- Le 20 parole più vicine a ogni soluzione: in media ${(100 * somma / soluzioni.length).toFixed(0)}% restano le stesse`);
out.push(`- Soluzioni con meno di metà delle 20 vicine uguali: ${deboli.length}${deboli.length ? ' (' + deboli.slice(0, 30).join(', ') + (deboli.length > 30 ? '…' : '') + ')' : ''}`);
out.push(`- Percentuale di una parola vicina (le 20 vecchie): cambia in media di ${(diffTot / Math.max(1, diffN)).toFixed(1)} punti; cambia di 5 punti o più in ${grandi} casi su ${diffN}\n`);
out.push('## Esempi (le 8 più vicine, prima → dopo)\n');
const esempi = righe.filter((_, i) => i % Math.max(1, Math.floor(righe.length / 15)) === 0).slice(0, 15);
for (const [p, a, b, c] of esempi) {
  out.push(`**${p}** (${c}/20 uguali)`);
  out.push(`- prima: ${a.slice(0, 8).map(([w, v]) => `${w} ${v.toFixed(0)}%`).join(', ')}`);
  out.push(`- dopo: ${b.slice(0, 8).map(([w, v]) => `${w} ${v.toFixed(0)}%`).join(', ')}\n`);
}
console.log(out.join('\n'));
