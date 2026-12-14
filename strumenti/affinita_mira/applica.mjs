// Dai punteggi di Mira ai 6 file che usano app e server: data/affinita/mira-<lingua>.json.gz (13/12/2026).
// Uso: node strumenti/affinita_mira/applica.mjs <punteggi.jsonl | punteggi_mira_20.json> [--verifica verifica.jsonl]
//        [--traduzioni traduzioni.json] [--uscita cartella]
// traduzioni.json = { en: { parolaItaliana: "english" }, es: {...}, pt, fr, de } (da mira_catalogo.py --traduzioni)
//
// Regole (decise il 13/12, spiegate in LEGGIMI.md), UGUALI IN TUTTE LE LINGUE:
//   - punteggio = 0,542·C + 0,385·R + 0,010·K + 0,063·F (pesi del documento «Motore di affinità»)
//   - coppie che Mira stessa, richiesta a parte, dice senza legame di significato (verifica: «no») → 5%
//     (es. montagna/forchetta, calcio/calzino: somiglianza di suono, non di senso)
//   - forme della soluzione che il gioco non conta come esatte (plurali.json) → 99%
//   - singolare e plurale della stessa parola: stesso punteggio (il più alto); se Mira ne ha giudicato uno, l'altro lo eredita
//   - forme esatte dell'enigma e parole fuori dal vocabolario della lingua: escluse
//   - altre lingue: la parola tradotta prende lo STESSO punteggio della parola italiana (se due parole
//     italiane hanno la stessa traduzione, vale la più alta); se la traduzione non è nel vocabolario della
//     lingua, la coppia manca in quella lingua (e manca anche in italiano? no: in italiano resta, vedi copertura)
//   - parole non giudicate: motore di base × scala, al massimo 30% (scala 1 in italiano, 0,3 nelle altre)
import { readFileSync, writeFileSync } from 'node:fs';
import { gzipSync } from 'node:zlib';
import { createHash } from 'node:crypto';
const A = new URL('../../', import.meta.url).pathname;
const arg = process.argv.slice(2);
const opz = (n, d) => { const i = arg.indexOf(n); return i >= 0 ? arg.splice(i, 2)[1] : d; };
const fileVerifica = opz('--verifica'), fileTraduzioni = opz('--traduzioni'), uscita = opz('--uscita', A + 'data/affinita/');
const fileVicine = opz('--vicine');
// enigmi approvati sul server (14/12/2026, Daily compresi): [{ id, parola, forme, lingue: { l: { accettate } } }]
// (GET /api/enigmi?tutti=1 col token del pod, stato «ok»). Prendono i punteggi della loro soluzione come quelli del catalogo.
const fileServer = opz('--server'); // parole nuove (parole_nuove.mjs / mira_parole.py vicine): {l, w, it, alt}
const [filePunteggi] = arg;
const P = [0.542, 0.385, 0.010, 0.063];
export const SCALA = { it: 1, en: 0.3, es: 0.3, pt: 0.3, fr: 0.3, de: 0.3 }, TETTO = 30;
const LINGUE = ['it', 'en', 'es', 'pt', 'fr', 'de'];

const punti = new Map(); // parola italiana soluzione -> Map(parola -> 0-100)
const metti = (s, w, v) => { if (!punti.has(s)) punti.set(s, new Map()); punti.get(s).set(w, v); };
const testo = readFileSync(filePunteggi, 'utf8');
if (filePunteggi.endsWith('.json')) {
  for (const [s, x] of Object.entries(JSON.parse(testo))) for (const [w, v] of Object.entries(x)) metti(s, w, v);
} else for (const r of testo.split('\n')) if (r.trim()) { const d = JSON.parse(r); metti(d.s, d.w, d.v ?? d.c.reduce((a, c, i) => a + c * P[i], 0)); }
const no = new Set();
if (fileVerifica) for (const r of readFileSync(fileVerifica, 'utf8').split('\n')) if (r.trim()) { const d = JSON.parse(r); if (!d.si) no.add(d.s + '\t' + d.w); }
const traduzioni = fileTraduzioni ? JSON.parse(readFileSync(fileTraduzioni, 'utf8')) : {};

const dati = A + 'apps/gioco/assets/dati/';
const pulisci = (x) => String(x || '').toLowerCase().normalize('NFC').replace(/[’`]/g, "'").replace(/\s+/g, ' ').trim();
const vocabolari = { it: new Set([...readFileSync(dati + 'vocabolario.txt', 'utf8').split('\n'), ...JSON.parse(readFileSync(A + 'data/affinita/extra.json'))]) };
for (const l of LINGUE.slice(1)) vocabolari[l] = new Set(readFileSync(A + 'data/motore/' + l + '/vocabolario.txt', 'utf8').split('\n'));
// parole nuove: fuori dal vocabolario, con l'equivalente che il gioco conosce (rucola → insalata) e, per le
// lingue straniere, la traduzione italiana da cui prendono il punteggio (stesso numero in tutte le lingue)
const nuove = Object.fromEntries(LINGUE.map(l => [l, {}])), nuoveIt = Object.fromEntries(LINGUE.map(l => [l, {}]));
const senzaEquivalente = Object.fromEntries(LINGUE.map(l => [l, 0]));
if (fileVicine) for (const r of readFileSync(fileVicine, 'utf8').split('\n')) if (r.trim()) {
  const d = JSON.parse(r), w = pulisci(d.w);
  if (!vocabolari[d.l] || vocabolari[d.l].has(w) || nuove[d.l][w]) continue;
  if (d.valida === false) { senzaEquivalente[d.l]++; continue; } // refuso o parola di un'altra lingua (lo dice Mira)
  const eq = (d.alt || []).map(pulisci).find(a => a !== w && vocabolari[d.l].has(a));
  if (!eq) { senzaEquivalente[d.l]++; continue; }
  nuove[d.l][w] = eq; if (d.l !== 'it' && d.it) nuoveIt[d.l][w] = pulisci(d.it);
}
const conosce = (l, w) => vocabolari[l].has(w) || w in nuove[l];
const plurali = new Map();
for (const [a, b] of JSON.parse(readFileSync(dati + 'plurali.json'))) { plurali.set(a, b); plurali.set(b, a); }
const cat = JSON.parse(readFileSync(dati + 'enigmi.json'));
const rev = JSON.parse(readFileSync(A + 'eco/revisione_catalogo.json'));
const lingueEnigmi = JSON.parse(readFileSync(dati + 'enigmi_lingue.json'));
// soluzione italiana -> enigmi (id) e forme esatte
const perParola = new Map();
const server = fileServer ? JSON.parse(readFileSync(fileServer, 'utf8')) : [];
for (const e of server) if (e.lingue && Object.keys(e.lingue).length && !lingueEnigmi[e.id]) lingueEnigmi[e.id] = { lingue: e.lingue };
for (const e of [...cat.enigmi, ...cat.classicaExtra, ...rev.filter(r => r.indizi && r.id)]) {
  const x = perParola.get(e.parola) || { ids: new Set(), esatte: new Set([e.parola]) };
  x.ids.add(e.id); for (const f of e.forme || []) x.esatte.add(f); perParola.set(e.parola, x);
}
// gli enigmi del server con la stessa soluzione di uno del catalogo prendono gli stessi punteggi (le forme esatte
// restano quelle del catalogo, così i numeri del catalogo non cambiano); le altre soluzioni usano le loro forme
const delCatalogo = new Set(perParola.keys());
for (const e of server) {
  const p = pulisci(e.parola), x = perParola.get(p) || { ids: new Set(), esatte: new Set([p]) };
  x.ids.add(e.id); if (!delCatalogo.has(p)) for (const f of e.forme || []) x.esatte.add(pulisci(f)); perParola.set(p, x);
  // senza lingue proprie sul server: prende quelle dell'enigma del catalogo con la stessa soluzione
  // (come faceva alias_server.mjs, così gli enigmi del server hanno i numeri anche nelle altre lingue)
  if (!lingueEnigmi[e.id]?.lingue) {
    const da = [...x.ids].sort().find((id) => id !== e.id && lingueEnigmi[id]?.lingue);
    if (da) lingueEnigmi[e.id] = lingueEnigmi[da];
  }
}

// ---- italiano: punteggi per soluzione
const conti = { coppie: 0, verificateNo: 0, formeSoluzione: 0, ereditate: 0, fuori: 0, esatte: 0, senzaEnigma: 0 };
const italiano = new Map(); // parola soluzione -> Map(parola -> 0-100, decimali)
for (const [s, m] of punti) {
  const info = perParola.get(s);
  if (!info) { conti.senzaEnigma++; continue; }
  const ex = info.esatte, voc = vocabolari.it, r = new Map();
  for (let [w, v] of m) {
    if (ex.has(w)) { conti.esatte++; continue; }
    if (!conosce('it', w)) { conti.fuori++; continue; }
    if (no.has(s + '\t' + w)) { v = 5; conti.verificateNo++; }
    r.set(w, v);
  }
  for (const [w, v] of [...r]) {
    const g = plurali.get(w);
    if (!g || ex.has(g) || !voc.has(g) || no.has(s + '\t' + w) || no.has(s + '\t' + g)) continue;
    if (!r.has(g)) conti.ereditate++;
    const top = Math.max(v, r.get(g) ?? 0); r.set(w, top); r.set(g, top);
  }
  const f = plurali.get(s);
  if (f && !ex.has(f) && voc.has(f)) { r.set(f, 99); conti.formeSoluzione++; }
  italiano.set(s, r); conti.coppie += r.size;
}

// ---- le 6 lingue: stessi numeri per le stesse coppie
const cent = (v) => Math.min(9999, Math.max(0, Math.round(v * 100)));
const uscite = Object.fromEntries(LINGUE.map(l => [l, {}]));
const origini = Object.fromEntries(LINGUE.map(l => [l, {}])); // per le prove: parola tradotta -> parola italiana
const copertura = Object.fromEntries(LINGUE.slice(1).map(l => [l, { coppie: 0, tradotte: 0, soluzioniOk: 0, soluzioniTot: 0 }]));
for (const [s, r] of [...italiano].sort((a, b) => a[0] < b[0] ? -1 : 1)) {
  for (const id of [...perParola.get(s).ids].sort()) {
    const o = {}; for (const [w, v] of [...r].sort((a, b) => b[1] - a[1])) o[w] = cent(v);
    uscite.it[id] = o;
    const el = lingueEnigmi[id]?.lingue;
    if (!el) continue;
    for (const l of LINGUE.slice(1)) {
      const T = traduzioni[l]; if (!T || !el[l]) continue;
      const acc = new Set((el[l].accettate || []).map(pulisci));
      const c = copertura[l];
      // controllo delle traduzioni: Mira ha tradotto la soluzione come gli enigmi già scritti?
      if (T[s]) { c.soluzioniTot++; if (acc.has(pulisci(T[s]))) c.soluzioniOk++; }
      const x = {}, da = {};
      for (const [w, v] of r) {
        if (v < 40 && !T[w]) continue; // le parole basse non si traducono (restano basse anche nell'altra lingua)
        c.coppie++;
        const f = pulisci(T[w]);
        if (!f || acc.has(f) || !conosce(l, f)) continue;
        c.tradotte++;
        if (!(f in x) || x[f] < cent(v)) { x[f] = cent(v); da[f] = w; }
      }
      // parole nuove straniere: stesso punteggio della loro traduzione italiana, se Mira l'ha giudicata
      for (const [f, wi] of Object.entries(nuoveIt[l])) {
        if (acc.has(f) || !r.has(wi)) continue;
        const v = cent(r.get(wi));
        if (!(f in x) || x[f] < v) { x[f] = v; da[f] = wi; }
      }
      uscite[l][id] = Object.fromEntries(Object.entries(x).sort((a, b) => b[1] - a[1]));
      origini[l][id] = da;
    }
  }
}
// una sola versione per tutte le lingue: cambia se cambia anche solo una lingua
const versione = createHash('sha256').update(JSON.stringify([uscite, nuove])).digest('hex').slice(0, 12);
for (const l of LINGUE) {
  const file = { formato: 1, versione, lingua: l, scala: SCALA[l], tetto: TETTO,
    nota: 'Punteggi di affinità dati da Mira (centesimi), uguali in tutte le lingue. Vedi strumenti/affinita_mira/LEGGIMI.md.', soluzioni: uscite[l],
    nuove: nuove[l], // parola fuori vocabolario → equivalente conosciuto (vale come lui dove Mira non l'ha giudicata)
    ...(l === 'it' ? {} : { origine: origini[l] }) }; // origine: da quale parola italiana viene ogni punteggio (prove)
  writeFileSync(uscita + 'mira-' + l + '.json.gz', gzipSync(JSON.stringify(file), { level: 9 }));
}
console.log(`versione ${versione}; italiano: ${Object.keys(uscite.it).length} enigmi, ${conti.coppie} coppie. Verificate «no» (al 5%): ${conti.verificateNo}; ` +
  `forme della soluzione al 99%: ${conti.formeSoluzione}; forme ereditate: ${conti.ereditate}; tolte forme esatte: ${conti.esatte}; fuori vocabolario: ${conti.fuori}; soluzioni senza enigma: ${conti.senzaEnigma}.`);
console.log('parole nuove con equivalente: ' + LINGUE.map(l => `${l} ${Object.keys(nuove[l]).length}`).join(', ') +
  '; senza equivalente (scartate): ' + LINGUE.map(l => `${l} ${senzaEquivalente[l]}`).join(', '));
for (const [l, c] of Object.entries(copertura)) console.log(`${l}: ${Object.keys(uscite[l]).length} enigmi, coppie tradotte nel vocabolario ${c.tradotte}/${c.coppie}` +
  (c.coppie ? ` (${(100 * c.tradotte / c.coppie).toFixed(1)}%)` : '') + `, soluzioni tradotte come negli enigmi ${c.soluzioniOk}/${c.soluzioniTot}` + (c.soluzioniTot ? ` (${(100 * c.soluzioniOk / c.soluzioniTot).toFixed(1)}%)` : ''));
