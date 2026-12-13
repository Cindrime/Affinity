// Prova ripetibile del ripiego su 20 soluzioni: per ognuna 5 parole legate e 5 parole senza legame
// (soluzioni20.json, scritte a mano prima della prova). Confronta il calcolo senza e con il ripiego.
// Uso: node strumenti/affinita_ripiego/prova20.mjs
import { readFileSync } from 'node:fs';
import { rigaPercentuali } from '../../eco/affinita.js';
import { caricaModello, evidenze } from './dati.mjs';

const modello = caricaModello();
const oro = JSON.parse(readFileSync(new URL('soluzioni20.json', import.meta.url)));
const riepilogo = { prima: {}, dopo: {} };
const righe = [];
const fmt = x => x.toFixed(1).replace('.', ',');
for (const [soluzione, [legate, slegate]] of Object.entries(oro)) {
  const ev = evidenze(modello, soluzione);
  const preparate = new Set(); for (let i = 0; i < ev.length; i += 2) preparate.add(ev[i]);
  const voci = {};
  for (const [nome, ripiego] of [['prima', false], ['dopo', true]]) {
    const riga = rigaPercentuali(modello, soluzione, ev, { ripiego });
    const v = w => riga[modello.indice.get(w)] / 100;
    const L = legate.map(v), S = slegate.map(v);
    const r = riepilogo[nome];
    let giuste = 0; for (const a of L) for (const b of S) if (a > b) giuste++;
    r.coppie = (r.coppie || 0) + giuste; r.totale = (r.totale || 0) + L.length * S.length;
    r.legate = (r.legate || []).concat(L); r.slegate = (r.slegate || []).concat(S);
    r.nuove = (r.nuove || []).concat(legate.filter(w => !preparate.has(modello.indice.get(w))).map(v));
    let sopra10 = 0; for (let i = 0; i < riga.length; i++) if (riga[i] >= 1000) sopra10++;
    r.sopra10 = (r.sopra10 || 0) + sopra10;
    voci[nome] = { v, sopra10 };
  }
  const nota = w => preparate.has(modello.indice.get(w)) ? '' : '*';
  righe.push(`| ${soluzione} | ${legate.map(w => `${w}${nota(w)} ${fmt(voci.prima.v(w))}→${fmt(voci.dopo.v(w))}`).join(', ')} | ${fmt(Math.max(...slegate.map(voci.prima.v)))}→${fmt(Math.max(...slegate.map(voci.dopo.v)))} | ${voci.prima.sopra10}→${voci.dopo.sopra10} |`);
}
const media = a => a.reduce((x, y) => x + y, 0) / a.length;
console.log('| Soluzione | Parole legate (* = coppia non preparata) prima→dopo % | Slegata più alta | Parole ≥10% nel vocabolario |');
console.log('|---|---|---|---|');
console.log(righe.join('\n'));
console.log();
for (const nome of ['prima', 'dopo']) {
  const r = riepilogo[nome];
  console.log(`${nome}: legate sopra le slegate ${r.coppie}/${r.totale} (${fmt(100 * r.coppie / r.totale)}%), media legate ${fmt(media(r.legate))}%, media legate non preparate ${fmt(media(r.nuove))}% (${r.nuove.length} parole), media slegate ${fmt(media(r.slegate))}%, parole ≥10% per soluzione ${fmt(r.sopra10 / 20)}`);
}
const albero = rigaPercentuali(modello, 'albero', evidenze(modello, 'albero'));
console.log('albero:', ['pino', 'vento', 'radice', 'candelabro', 'fazzoletto'].map(w => `${w} ${fmt(albero[modello.indice.get(w)] / 100)}%`).join(', '));
