// Prova prima/dopo sulle 20 soluzioni di strumenti/affinita_4pesi/soluzioni20.json (5 legate + 5 slegate ciascuna).
// Confronta: modello di base dell'archivio di oggi, modello a 4 pesi (PR 197), archivio CON Mira com'è servito
// ai telefoni (strumenti/archivio_mira.mjs, letto dai byte veri) e righe del server (/api/affinita/riga).
// Uso: node strumenti/affinita_mira/prova_archivio.mjs [data/affinita/mira.json.gz]
import { readFileSync } from 'node:fs';
import { gunzipSync } from 'node:zlib';
const A = new URL('../../', import.meta.url).pathname;
const { rigaPercentuali } = await import(A + 'eco/affinita.js');
const { caricaModello, evidenze } = await import(A + 'strumenti/affinita_4pesi/dati.mjs');
const { archivioConMira, indiceParole, applicaRiga } = await import(A + 'strumenti/archivio_mira.mjs');
const { intestazione } = await import(A + 'strumenti/archivio_affinita.mjs');
const m = caricaModello();
const mira = JSON.parse(gunzipSync(readFileSync(process.argv[2] || A + 'data/affinita/mira.json.gz')));
const dati = A + 'apps/gioco/assets/dati/';
const archivio = new Uint8Array(readFileSync(dati + 'affinita.bin')), motivi = readFileSync(dati + 'motivi_affinita.gz');
const indice = indiceParole(readFileSync(dati + 'vocabolario.txt', 'utf8'), JSON.parse(readFileSync(A + 'data/affinita/extra.json')));
const { archivio: conMira } = archivioConMira(archivio, motivi, mira, indice);
const riga = (arc, s) => {
  const h = intestazione(arc), n = arc[0] | (arc[1] << 8) | (arc[2] << 16) | (arc[3] << 24);
  const x = h.righe[s]; if (!x) return null;
  const g = gunzipSync(arc.subarray(4 + n + x[0], 4 + n + x[0] + x[1]));
  return new Uint16Array(g.buffer, g.byteOffset, g.length / 2);
};
const sol = JSON.parse(readFileSync(A + 'strumenti/affinita_4pesi/soluzioni20.json'));
const modelli = { base: [], quattro: [], mira: [] };
const tab = [];
let nelArchivio = 0;
for (const [s, [L, S]] of Object.entries(sol)) {
  const ev = evidenze(m, s);
  const base = riga(archivio, s) || rigaPercentuali(m, s, ev);
  const q = rigaPercentuali(m, s, ev, { quattro: [54.2, 38.5, 1, 6.3] });
  let r = riga(conMira, s);
  if (r) nelArchivio++;
  else { r = rigaPercentuali(m, s, ev); applicaRiga(r, mira.soluzioni[s], indice); } // come /api/affinita/riga
  const v = (rr, w) => rr[m.indice.get(w)] / 100;
  for (const [nome, rr] of [['base', base], ['quattro', q], ['mira', r]]) modelli[nome].push({ L: L.map(w => v(rr, w)), S: S.map(w => v(rr, w)) });
  tab.push(`| ${s} | ${L.map(w => `${w} ${v(base, w).toFixed(0)}→${v(r, w).toFixed(0)}`).join(', ')} | ${Math.max(...S.map(w => v(base, w))).toFixed(0)}→${Math.max(...S.map(w => v(r, w))).toFixed(0)} |`);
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
console.log(`(${nelArchivio} soluzioni lette dall'archivio con Mira, le altre ${20 - nelArchivio} dalle righe del server)`);
