// Coppie da far ricontrollare a Mira con «sì/no» (fase 3 di mira_catalogo.py, file sospette.json sul pod).
// Sospetta = Mira dà ≥ 40% ma nel modello di base non c'è nessun segnale (né frasi in comune, né relazioni,
// né categoria) e nei vettori la parola è lontana dalla soluzione (oltre la 3.000ª più vicina).
// È il caso di montagna/forchetta 79 e calcio/calzino 45; ci cadono anche coppie giuste senza dati
// (pino/resina), che la verifica lascia passare.
// Uso: node strumenti/affinita_mira/sospette.mjs punteggi_catalogo.jsonl > sospette.json
import { readFileSync } from 'node:fs';
const A = new URL('../../', import.meta.url).pathname;
const { classifica, posizione } = await import(A + 'eco/affinita.js');
const { caricaModello, evidenze } = await import(A + 'strumenti/affinita_4pesi/dati.mjs');
const m = caricaModello();
const P = [0.542, 0.385, 0.010, 0.063];
const per = new Map();
const testo = readFileSync(process.argv[2], 'utf8');
if (process.argv[2].endsWith('.json')) {
  for (const [s, x] of Object.entries(JSON.parse(testo))) per.set(s, Object.entries(x));
} else for (const r of testo.split('\n')) if (r.trim()) {
  const d = JSON.parse(r); const v = d.v ?? d.c.reduce((a, c, i) => a + c * P[i], 0);
  if (!per.has(d.s)) per.set(d.s, []); per.get(d.s).push([d.w, v]);
}
const out = [];
for (const [s, coppie] of per) {
  const t = m.indice.get(s); if (t === undefined) continue;
  const ev = evidenze(m, s), seg = new Map(); for (let i = 0; i < ev.length; i += 2) seg.set(ev[i], ev[i + 1]);
  const ord = classifica(m, t);
  const { norme, vettori, dimensioni: d } = m;
  for (const [w, v] of coppie) {
    const i = m.indice.get(w); if (i === undefined || v < 40 || seg.get(i)) continue;
    let pos = Infinity;
    if (norme[i] && norme[t]) { let x = 0; for (let k = 0; k < d; k++) x += vettori[i*d+k]*vettori[t*d+k]; pos = posizione(ord, x / (norme[i]*norme[t])); }
    if (pos > 3000) out.push([s, w]);
  }
}
process.stdout.write(JSON.stringify(out));
console.error(out.length + ' coppie sospette');
