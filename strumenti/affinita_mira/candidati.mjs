// Per ogni soluzione: ~300 parole candidate da far giudicare a Mira.
// = test (5 legate + 5 slegate) + prime 130 per modello 4 pesi + prime 110 per vettori + 50 comuni a caso (controllo).
import { readFileSync, writeFileSync } from 'node:fs';
const A = new URL('../../', import.meta.url).pathname;
const { rigaPercentuali } = await import(A + 'eco/affinita.js');
const { caricaModello, evidenze } = await import(A + 'strumenti/affinita_4pesi/dati.mjs');
const m = caricaModello();
const sol = JSON.parse(readFileSync(A + 'strumenti/affinita_4pesi/soluzioni20.json'));
const parole = []; for (const [w, i] of m.indice) parole[i] = w;
const LIM = 30000; // solo parole abbastanza comuni
const ok = i => i < LIM && /^[a-zà-ù]{3,}$/.test(parole[i]);
let seme = 7; const rnd = () => (seme = (seme * 1103515245 + 12345) % 2147483648) / 2147483648;
const out = {};
for (const [s, [L, S]] of Object.entries(sol)) {
  const t = m.indice.get(s);
  const r4 = rigaPercentuali(m, s, evidenze(m, s), { quattro: [54.2, 38.5, 1, 6.3] });
  const { norme, vettori, dimensioni: d } = m;
  const cos = new Float64Array(norme.length);
  for (let i = 0; i < cos.length; i++) { if (i === t || !norme[i]) { cos[i] = -2; continue; } let x = 0; for (let k = 0; k < d; k++) x += vettori[i*d+k]*vettori[t*d+k]; cos[i] = x/(norme[i]*norme[t]); }
  const idx = [...Array(Math.min(norme.length, LIM)).keys()].filter(i => i !== t && ok(i));
  const set = new Set([...L, ...S]);
  for (const i of [...idx].sort((a, b) => r4[b] - r4[a]).slice(0, 130)) set.add(parole[i]);
  for (const i of [...idx].sort((a, b) => cos[b] - cos[a])) { if (set.size >= 250) break; set.add(parole[i]); }
  while (set.size < 300) { const i = Math.floor(rnd() * 5000); if (ok(i) && i !== t) set.add(parole[i]); }
  out[s] = [...set];
}
writeFileSync(new URL('candidati20.json', import.meta.url), JSON.stringify(out));
console.log(Object.entries(out).map(([s, a]) => s + ':' + a.length + ' ' + a.slice(10, 22).join(',')).join('\n'));
