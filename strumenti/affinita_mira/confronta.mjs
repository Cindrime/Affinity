// Confronta i punteggi di Mira (4 criteri, pesi del documento) con il modello attuale e il modello a 4 pesi.
// Uso: node strumenti/affinita_mira/confronta.mjs [punteggi_mira_20.json | risultati.jsonl]
import { readFileSync } from 'node:fs';
const A = new URL('../../', import.meta.url).pathname;
const { rigaPercentuali } = await import(A + 'eco/affinita.js');
const { caricaModello, evidenze } = await import(A + 'strumenti/affinita_4pesi/dati.mjs');
const P = [54.2, 38.5, 1, 6.3];
const m = caricaModello();
const sol = JSON.parse(readFileSync(new URL('../affinita_4pesi/soluzioni20.json', import.meta.url)));
const file = process.argv[2] || new URL('punteggi_mira_20.json', import.meta.url).pathname;
let mira = {};
if (file.endsWith('.jsonl')) {
  for (const r of readFileSync(file, 'utf8').split('\n').filter(Boolean)) {
    const d = JSON.parse(r); (mira[d.s] ||= {})[d.w] = d.crit.reduce((t, c, i) => t + c * P[i], 0) / 100;
  }
} else mira = JSON.parse(readFileSync(file, 'utf8')); // già combinati coi pesi, arrotondati
const fmt = x => Number.isNaN(x) || x === undefined ? '–' : x.toFixed(1).replace('.', ',');
const media = a => a.reduce((x, y) => x + y, 0) / a.length;
const tot = { attuale: [0, 0, [], []], quattro: [0, 0, [], []], mira: [0, 0, [], []] };
console.log('| Soluzione | Parole legate: attuale / 4 pesi / Mira | Slegata più alta (att / 4p / Mira) | Prime 8 per Mira |');
console.log('|---|---|---|---|');
for (const [s, [L, S]] of Object.entries(sol)) {
  const ev = evidenze(m, s);
  const ra = rigaPercentuali(m, s, ev), r4 = rigaPercentuali(m, s, ev, { quattro: P });
  const v = { attuale: w => ra[m.indice.get(w)] / 100, quattro: w => r4[m.indice.get(w)] / 100, mira: w => mira[s]?.[w] };
  for (const [k, f] of Object.entries(v)) {
    const l = L.map(f), u = S.map(f), t = tot[k];
    for (const a of l) for (const b of u) { if (a === undefined || b === undefined) continue; t[1]++; if (a > b) t[0]++; }
    t[2].push(...l.filter(x => x !== undefined)); t[3].push(...u.filter(x => x !== undefined));
  }
  const top = Object.entries(mira[s] || {}).sort((a, b) => b[1] - a[1]).slice(0, 8).map(([w, x]) => `${w} ${Math.round(x)}`).join(', ');
  console.log(`| ${s} | ${L.map(w => `${w} ${fmt(v.attuale(w))}/${fmt(v.quattro(w))}/${fmt(v.mira(w))}`).join(', ')} | ${['attuale', 'quattro', 'mira'].map(k => fmt(Math.max(...S.map(v[k]).filter(x => x !== undefined)))).join(' / ')} | ${top} |`);
}
console.log();
for (const [k, t] of Object.entries(tot))
  console.log(`${k}: legate sopra le slegate ${t[0]}/${t[1]} (${fmt(100 * t[0] / t[1])}%), media legate ${fmt(media(t[2]))}%, media slegate ${fmt(media(t[3]))}%`);
