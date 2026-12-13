// Taratura ripetibile delle due scale continue del modello a 4 pesi (TARATURA_4 in eco/affinita.js).
// Stessi file + stesso seme = stessi numeri. Uso: node strumenti/affinita_4pesi/calibra.mjs [--scrivi]
//
// 1) Co-occorrenza → punteggio 0-100. Il byte «contesto» viene dalla frequenza delle due parole nella
//    stessa frase (almeno 2 frasi). Il punteggio è il percentile del byte fra tutte le coppie
//    osservate: 100 × percentile (mediana → circa 50, 90° percentile → circa 90). Così le coppie
//    deboli, quasi sempre parole comunissime («oggi», «invece», «durante»), restano basse.
// 2) Posizione nei vettori → punteggio 0-100. Su 200 soluzioni scelte a caso (seme fisso) si conta,
//    per fascia di posizione, quante parole hanno almeno un legame documentato (co-occorrenza,
//    relazione, categoria forte o semantica). Questa «precisione» scende con la posizione; la curva è
//    precisione(fascia) / precisione(prime 10) × TETTO_VETTORI. Il tetto è 85, come le situazioni
//    editoriali: i soli vettori non devono mai valere quanto un legame scritto.
import { readFileSync, writeFileSync } from 'node:fs';
import { caricaModello, frammento } from './dati.mjs';

const TETTO_VETTORI = 85;
const modello = caricaModello(), N = modello.norme.length;
const { norme, vettori, dimensioni: d } = modello;

const cooc = [], candidate = [];
for (let n = 0; n < 64; n++) for (const [parola, ev] of Object.entries(frammento(n))) {
  if (!modello.indice.has(parola)) continue;
  if (ev.length >= 80) candidate.push(parola);
  for (let i = 1; i < ev.length; i += 2) if (ev[i] & 255) cooc.push(ev[i] & 255);
}
cooc.sort((a, b) => a - b);
const percentile = v => { let lo = 0, hi = cooc.length; while (lo < hi) { const m = (lo + hi) >> 1; if (cooc[m] <= v) lo = m + 1; else hi = m; } return lo / cooc.length; };
const puntiCooc = [];
for (let v = 1; v <= 100; v++) { const y = Math.round(1000 * percentile(v)) / 10; if (!puntiCooc.length || y !== puntiCooc.at(-1)[1] || v === 100) puntiCooc.push([v, y]); }
// tiene solo i punti dove la curva cambia pendenza in modo visibile (al massimo ~25)
const coocCorti = puntiCooc.filter((p, i) => i === 0 || i === puntiCooc.length - 1 || p[0] <= 30 || p[0] % 10 === 0);
console.log(`co-occorrenza: ${cooc.length} coppie osservate; mediana byte ${cooc[cooc.length >> 1]}`);

candidate.sort();
let seme = 20261213;
const caso = () => (seme = (seme * 1103515245 + 12345) % 2147483648) / 2147483648;
const scelte = new Set();
while (scelte.size < Math.min(200, candidate.length)) scelte.add(candidate[Math.floor(caso() * candidate.length)]);
const fasce = [0, 10, 30, 100, 300, 1000, 3000, 10000, 30000, N];
const colpi = fasce.map(() => 0), totali = fasce.map(() => 0);
const coseni = new Float32Array(N), ordine = new Uint32Array(N);
for (const parola of scelte) {
  const t = modello.indice.get(parola), ev = frammento(t % 64)[parola];
  const segnali = new Map(); for (let i = 0; i < ev.length; i += 2) segnali.set(ev[i], ev[i + 1]);
  for (let i = 0; i < N; i++) {
    ordine[i] = i;
    if (i === t || !norme[i] || !norme[t]) { coseni[i] = -2; continue; }
    let x = 0; for (let k = 0; k < d; k++) x += vettori[i * d + k] * vettori[t * d + k];
    coseni[i] = x / (norme[i] * norme[t]);
  }
  ordine.sort((a, b) => coseni[b] - coseni[a] || a - b);
  let f = 0;
  for (let r = 0; r < N; r++) {
    const i = ordine[r]; if (coseni[i] < -1) continue;
    while (r >= fasce[f + 1]) f++;
    totali[f]++;
    const s = segnali.get(i) || 0;
    if ((s & 255) || ((s >>> 8) & 255) || ((s >>> 16) & 255) >= 75 || (s >>> 24)) colpi[f]++;
  }
}
const prec = fasce.slice(0, -1).map((_, j) => colpi[j] / totali[j]);
const puntiVettori = [];
let tetto = Infinity;
fasce.slice(0, -1).forEach((x, j) => {
  const centro = j === 0 ? 0 : Math.sqrt(x * fasce[j + 1]);
  tetto = Math.min(tetto, Math.round(10 * TETTO_VETTORI * prec[j] / prec[0]) / 10); // mai più alto per parole più lontane
  puntiVettori.push([Math.round(1000 * Math.log1p(centro)) / 1000, tetto]);
  console.log(`posizioni ${x}-${fasce[j + 1]}: ${(100 * prec[j]).toFixed(2)}% con legame documentato → ${tetto}`);
});
puntiVettori.push([Math.round(1000 * Math.log1p(N)) / 1000, 0]);
const taratura = { cooc: coocCorti, vettori: puntiVettori };
console.log(JSON.stringify(taratura));
if (process.argv.includes('--scrivi')) {
  const p = new URL('../../eco/affinita.js', import.meta.url);
  const testo = readFileSync(p, 'utf8').replace(/export const TARATURA_4 = Object\.freeze\([^;]*\);/, `export const TARATURA_4 = Object.freeze(${JSON.stringify(taratura)});`);
  writeFileSync(p, testo);
  console.log('Scritto in eco/affinita.js');
}
