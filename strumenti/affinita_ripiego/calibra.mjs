// Ricalcola i punti del ripiego (RIPIEGO in eco/affinita.js) dalle coppie GIÀ preparate:
// per ogni fascia di posizione nei vettori, la mediana del punteggio che quelle coppie hanno davvero.
// Ripetibile: stesso seme, stessi file → stessi numeri. Uso: node strumenti/affinita_ripiego/calibra.mjs [--scrivi]
import { readFileSync, writeFileSync } from 'node:fs';
import { centesimi, classifica, posizione } from '../../eco/affinita.js';
import { caricaModello, frammento } from './dati.mjs';

const modello = caricaModello();
const candidate = [];
for (let n = 0; n < 64; n++) for (const [parola, ev] of Object.entries(frammento(n)))
  if (ev.length >= 80 && modello.indice.has(parola)) candidate.push(parola);
candidate.sort();
let seme = 20261213; // generatore semplice e fisso
const caso = () => (seme = (seme * 1103515245 + 12345) % 2147483648) / 2147483648;
const scelte = new Set();
while (scelte.size < Math.min(400, candidate.length)) scelte.add(candidate[Math.floor(caso() * candidate.length)]);

// Oltre le 10.000 parole più vicine i vettori non distinguono più una parola legata da una qualsiasi
// (là le coppie preparate sono scelte apposta e non rappresentano i tentativi a caso): il ripiego
// scende fino a spegnersi a 30.000, dove resta il calcolo di prima.
const fasce = [0, 10, 30, 100, 300, 1000, 3000, 10000], spento = 30000;
const valori = fasce.slice(1).map(() => []);
for (const parola of scelte) {
  const t = modello.indice.get(parola), ev = frammento(t % 64)[parola], ordinati = classifica(modello, t);
  const { norme, vettori, dimensioni } = modello;
  for (let i = 0; i < ev.length; i += 2) {
    const g = ev[i], s = ev[i + 1];
    if (g === t || !norme[g]) continue;
    let dot = 0;
    for (let k = 0; k < dimensioni; k++) dot += vettori[g * dimensioni + k] * vettori[t * dimensioni + k];
    const c = dot / (norme[g] * norme[t]);
    const p = posizione(ordinati, c);
    const f = fasce.findIndex((x, j) => p >= x && p < fasce[j + 1]);
    if (f < 0) continue;
    valori[f].push(centesimi(s & 255, (s >>> 8) & 255, (s >>> 16) & 255, s >>> 24, 100 * Math.max(0, Math.min(1, c))));
  }
}
const mediana = a => { const b = [...a].sort((x, y) => x - y); return b.length ? b[b.length >> 1] : null; };
let punti = [], tetto = Infinity;
for (let j = 0; j < valori.length; j++) {
  if (!valori[j].length) continue;
  const centro = Math.round(Math.sqrt(Math.max(1, fasce[j]) * fasce[j + 1]));
  tetto = Math.min(tetto, mediana(valori[j])); // mai più alto per parole più lontane
  punti.push([centro, tetto]);
  console.log(`posizioni ${fasce[j]}-${fasce[j + 1]}: ${valori[j].length} coppie, mediana ${(mediana(valori[j]) / 100).toFixed(2)}%`);
}
punti.push([fasce.at(-1), tetto], [spento, 0]);
console.log(JSON.stringify(punti));
if (process.argv.includes('--scrivi')) {
  const p = new URL('../../eco/affinita.js', import.meta.url);
  const testo = readFileSync(p, 'utf8').replace(/export const RIPIEGO = Object\.freeze\([^;]*\);/, `export const RIPIEGO = Object.freeze(${JSON.stringify(punti)});`);
  writeFileSync(p, testo);
  console.log('Scritto in eco/affinita.js');
}
