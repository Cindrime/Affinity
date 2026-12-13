// Prova ripetibile del modello a 4 pesi contro il modello attuale (30/30/25/10/5).
// 1) 20 soluzioni con 5 parole legate e 5 senza legame (soluzioni20.json, scritte a mano prima
//    della prova, le stesse della PR del ripiego); 2) gli esempi del documento (esempi_documento.json).
// Uso: node strumenti/affinita_4pesi/prova.mjs [pesi]   es. "54.2,38.5,1,6.3" (predefiniti)
import { readFileSync } from 'node:fs';
import { rigaPercentuali, criteri4, classifica, posizione } from '../../eco/affinita.js';
import { caricaModello, evidenze } from './dati.mjs';

const pesi = (process.argv[2] || '54.2,38.5,1,6.3').split(',').map(Number);
const modello = caricaModello();
const leggi = n => JSON.parse(readFileSync(new URL(n, import.meta.url)));
const fmt = x => x.toFixed(1).replace('.', ',');
const media = a => a.reduce((x, y) => x + y, 0) / a.length;
const righe = s => {
  const ev = evidenze(modello, s);
  return { ev, prima: rigaPercentuali(modello, s, ev), dopo: rigaPercentuali(modello, s, ev, { quattro: pesi }) };
};
const val = (riga, w) => modello.indice.has(w) ? riga[modello.indice.get(w)] / 100 : NaN;
const conta = (riga, soglia) => { let n = 0; for (const x of riga) if (x >= soglia * 100) n++; return n; };

console.log(`Pesi: contesto ${pesi[0]}, relazioni ${pesi[1]}, concetto ${pesi[2]}, famiglia ${pesi[3]}\n`);
console.log('| Soluzione | Parole legate prima→dopo % | Slegata più alta | Parole ≥50% | Parole ≥10% |');
console.log('|---|---|---|---|---|');
const tot = { prima: {}, dopo: {} };
for (const [s, [L, S]] of Object.entries(leggi('soluzioni20.json'))) {
  const r = righe(s);
  for (const k of ['prima', 'dopo']) {
    const l = L.map(w => val(r[k], w)), u = S.map(w => val(r[k], w)), t = tot[k];
    let ok = 0; for (const a of l) for (const b of u) if (a > b) ok++;
    t.ok = (t.ok || 0) + ok; t.n = (t.n || 0) + l.length * u.length;
    t.l = (t.l || []).concat(l); t.u = (t.u || []).concat(u);
    t.c50 = (t.c50 || 0) + conta(r[k], 50); t.c10 = (t.c10 || 0) + conta(r[k], 10);
  }
  console.log(`| ${s} | ${L.map(w => `${w} ${fmt(val(r.prima, w))}→${fmt(val(r.dopo, w))}`).join(', ')} | ${fmt(Math.max(...S.map(w => val(r.prima, w))))}→${fmt(Math.max(...S.map(w => val(r.dopo, w))))} | ${conta(r.prima, 50)}→${conta(r.dopo, 50)} | ${conta(r.prima, 10)}→${conta(r.dopo, 10)} |`);
}
console.log();
for (const k of ['prima', 'dopo']) {
  const t = tot[k];
  console.log(`${k}: legate sopra le slegate ${t.ok}/${t.n} (${fmt(100 * t.ok / t.n)}%), media legate ${fmt(media(t.l))}%, media slegate ${fmt(media(t.u))}%, parole ≥50% per soluzione ${fmt(t.c50 / 20)}, ≥10% ${fmt(t.c10 / 20)}`);
}

console.log('\nEsempi del documento (C R K F = i quattro criteri calcolati)\n');
console.log('| Soluzione | Parola | Documento | Prima | Dopo | C R K F |');
console.log('|---|---|---|---|---|---|');
const doc = leggi('esempi_documento.json');
for (const [s, voci] of Object.entries(doc)) {
  if (s.startsWith('_')) continue;
  const r = righe(s), t = modello.indice.get(s), ord = classifica(modello, t);
  const seg = new Map(); for (let i = 0; i < r.ev.length; i += 2) seg.set(r.ev[i], r.ev[i + 1]);
  for (const [w, atteso] of Object.entries(voci)) {
    const i = modello.indice.get(w);
    if (i === undefined) { console.log(`| ${s} | ${w} | ${fmt(atteso)} | – | – | parola non nel vocabolario |`); continue; }
    const { norme, vettori, dimensioni: d } = modello; let x = 0;
    for (let k = 0; k < d; k++) x += vettori[i * d + k] * vettori[t * d + k];
    const c = norme[i] && norme[t] ? x / (norme[i] * norme[t]) : 0;
    const crit = criteri4(seg.get(i) || 0, norme[i] ? posizione(ord, c) : null).map(Math.round);
    console.log(`| ${s} | ${w} | ${fmt(atteso)} | ${fmt(val(r.prima, w))} | ${fmt(val(r.dopo, w))} | ${crit.join(' ')} |`);
  }
}
