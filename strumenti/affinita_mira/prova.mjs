// Prova prima/dopo sulle soluzioni di strumenti/affinita_4pesi/soluzioni20.json che sono nel catalogo
// (5 parole legate + 5 slegate ciascuna), con la stessa regola di app e server (eco/affinita_mira.js):
// modello di base dell'archivio di oggi, modello a 4 pesi (PR 197), base + punteggi di Mira.
// Nelle altre lingue: stessa coppia tradotta, stesso numero (controllato coppia per coppia).
// Uso: node strumenti/affinita_mira/prova.mjs
import { readFileSync } from 'node:fs';
import { gunzipSync } from 'node:zlib';
const A = new URL('../../', import.meta.url).pathname;
const { rigaPercentuali } = await import(A + 'eco/affinita.js');
const { applica } = await import(A + 'eco/affinita_mira.js');
const { caricaModello, evidenze } = await import(A + 'strumenti/affinita_4pesi/dati.mjs');
const m = caricaModello();
const leggi = l => JSON.parse(gunzipSync(readFileSync(A + 'data/affinita/mira-' + l + '.json.gz')));
const it = leggi('it');
const cat = JSON.parse(readFileSync(A + 'apps/gioco/assets/dati/enigmi.json'));
const idDi = new Map([...cat.enigmi, ...cat.classicaExtra].map(e => [e.parola, e.id]));
const sol = JSON.parse(readFileSync(A + 'strumenti/affinita_4pesi/soluzioni20.json'));
const modelli = { base: [], quattro: [], mira: [] };
const tab = [];
for (const [s, [L, S]] of Object.entries(sol)) {
  const id = idDi.get(s); if (!id || !it.soluzioni[id]) continue;
  const ev = evidenze(m, s);
  const base = rigaPercentuali(m, s, ev), q = rigaPercentuali(m, s, ev, { quattro: [54.2, 38.5, 1, 6.3] });
  const v = (rr, w) => rr[m.indice.get(w)] / 100;
  const vm = w => applica(it, id, w, v(base, w));
  modelli.base.push({ L: L.map(w => v(base, w)), S: S.map(w => v(base, w)) });
  modelli.quattro.push({ L: L.map(w => v(q, w)), S: S.map(w => v(q, w)) });
  modelli.mira.push({ L: L.map(vm), S: S.map(vm) });
  tab.push(`| ${s} | ${L.map(w => `${w} ${v(base, w).toFixed(0)}→${vm(w).toFixed(0)}`).join(', ')} | ${Math.max(...S.map(w => v(base, w))).toFixed(0)}→${Math.max(...S.map(vm)).toFixed(0)} |`);
}
console.log('| Soluzione | Legate: prima→dopo (%) | Slegata più alta prima→dopo |\n|---|---|---|\n' + tab.join('\n') + '\n');
for (const [nome, righe] of Object.entries(modelli)) {
  let ok = 0, tot = 0, sl = 0, ss = 0, nl = 0, ns = 0;
  for (const { L, S } of righe) {
    for (const a of L) for (const b of S) { tot++; if (a > b) ok++; }
    for (const a of L) { sl += a; nl++; } for (const b of S) { ss += b; ns++; }
  }
  console.log(`${nome}: legate sopra le slegate ${ok}/${tot} (${(100 * ok / tot).toFixed(1)}%), media legate ${(sl / nl).toFixed(1)}%, media slegate ${(ss / ns).toFixed(1)}%`);
}
// uniformità fra le lingue
for (const l of ['en', 'es', 'pt', 'fr', 'de']) {
  const f = leggi(l); let n = 0, uguali = 0;
  for (const [id, p] of Object.entries(f.soluzioni)) for (const [w, v] of Object.entries(p)) { n++; if (v === it.soluzioni[id][f.origine[id][w]]) uguali++; }
  console.log(`${l}: ${uguali}/${n} coppie con lo stesso numero dell'italiano, ${Object.keys(f.soluzioni).length} enigmi`);
}
