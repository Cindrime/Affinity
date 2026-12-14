// Punteggi di Mira anche per gli enigmi del SERVER (14/12/2026).
// I file data/affinita/mira-<l>.json.gz sono per id di enigma, ma Mira giudica la coppia (soluzione, parola):
// un enigma approvato sul server (aehtra-…, Daily compresi) con la stessa soluzione di un enigma del catalogo
// già giudicato prende gli stessi punteggi, in tutte e 6 le lingue. Quelli con soluzioni mai giudicate restano
// al motore di base finché Mira non le giudica (mira_catalogo.py sul pod).
//
// Uso: ELENCO=/percorso/approvati.json node strumenti/affinita_mira/alias_server.mjs
//   ELENCO = [{ "id": "aehtra-763", "parola": "origami" }, …]  (GET /api/enigmi?tutti=1 col token del pod, stato «ok»)
// Riscrive i 6 file con una versione nuova (le app li riscaricano da sole).
import { readFileSync, writeFileSync } from 'node:fs';
import { gunzipSync, gzipSync } from 'node:zlib';
import { createHash } from 'node:crypto';

const A = new URL('../../', import.meta.url).pathname;
const LINGUE = ['it', 'en', 'es', 'pt', 'fr', 'de'];
const elenco = JSON.parse(readFileSync(process.env.ELENCO, 'utf8'));
const cat = JSON.parse(readFileSync(A + 'apps/gioco/assets/dati/enigmi.json'));
const rev = JSON.parse(readFileSync(A + 'eco/revisione_catalogo.json'));
const file = Object.fromEntries(LINGUE.map(l => [l, JSON.parse(gunzipSync(readFileSync(A + `data/affinita/mira-${l}.json.gz`)))]));

// soluzione italiana → id del catalogo già giudicato da Mira
const perParola = new Map();
for (const e of [...cat.enigmi, ...cat.classicaExtra, ...rev.filter(r => r.indizi)])
  if (file.it.soluzioni[e.id] && !perParola.has(e.parola)) perParola.set(e.parola, e.id);

let aggiunti = 0, gia = 0, mancano = 0;
const senza = new Set();
for (const { id, parola } of elenco) {
  if (file.it.soluzioni[id]) { gia++; continue; }
  const da = perParola.get(String(parola || '').trim().toLowerCase());
  if (!da) { mancano++; senza.add(parola); continue; }
  for (const l of LINGUE) {
    if (file[l].soluzioni[da]) file[l].soluzioni[id] = file[l].soluzioni[da];
    if (file[l].origine?.[da]) file[l].origine[id] = file[l].origine[da];
  }
  aggiunti++;
}
const versione = createHash('sha256').update(JSON.stringify([LINGUE.map(l => file[l].soluzioni), LINGUE.map(l => file[l].nuove)])).digest('hex').slice(0, 12);
for (const l of LINGUE) {
  file[l].versione = versione;
  writeFileSync(A + `data/affinita/mira-${l}.json.gz`, gzipSync(JSON.stringify(file[l]), { level: 9 }));
}
console.log(`versione ${versione}: enigmi del server ${elenco.length}; già con punteggi ${gia}; presi dalla stessa soluzione del catalogo ${aggiunti}; ` +
  `soluzioni mai giudicate da Mira ${mancano} (${senza.size} parole diverse).`);
