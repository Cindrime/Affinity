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
import { readFileSync, writeFileSync, rmSync, mkdirSync } from 'node:fs';
import { PARTI_MIRA, parteMira, righeMira } from '../../eco/affinita_mira.js';
import { gzipSync } from 'node:zlib';
import { createHash } from 'node:crypto';
const A = new URL('../../', import.meta.url).pathname;
const arg = process.argv.slice(2);
const opz = (n, d) => { const i = arg.indexOf(n); return i >= 0 ? arg.splice(i, 2)[1] : d; };
const fileVerifica = opz('--verifica'), fileTraduzioni = opz('--traduzioni'), uscita = opz('--uscita', A + 'data/affinita/');
const fileVicine = opz('--vicine');
// parole straniere vicine alle soluzioni tradotte in italiano da Mira (mira_ricontrollo.py, ritradotte.jsonl: {l, f, it}):
// la parola straniera prende il numero della sua traduzione italiana, se Mira l'ha giudicata (stesso numero in tutte le lingue)
const fileRitradotte = opz('--ritradotte');
// enigmi approvati sul server (14/12/2026, Daily compresi): [{ id, parola, forme, lingue: { l: { accettate } } }]
// (GET /api/enigmi?tutti=1 col token del pod, stato «ok»). Prendono i punteggi della loro soluzione come quelli del catalogo.
// giudizi diretti di Mira per lingua (mira_tutte.py, vicine.jsonl: {l, s, a, n, r: {parola: punteggio}}): Mira ha letto le
// parole più vicine a ogni soluzione nella SUA lingua e ha scritto solo quelle legate. Più file separati da virgola.
const fileTriage = opz('--triage');
// rigiudicate (18/12/2026, Andrei: «più parole possibili»): punteggi sospetti (≥ 50 con vettori lontanissimi dalla soluzione,
// es. tractor/bulb 89, tiber/weise 83) che Mira ha giudicato di nuovo parola per parola (mira_tutte.py PAROLE=1 PROMPT=tutte:
// {l, s, w: [parole mandate], r: {parola: 0-100}}). Il nuovo giudizio SOSTITUISCE quello vecchio in quella lingua:
// 0 = nessun legame (la parola esce, vale 0%); parola mandata ma senza risposta = resta com'era. Più file separati da virgola.
const fileRigiudica = opz('--rigiudica');
// legami deboli SOLO SUL SERVER (19/12/2026, Andrei: «tutti i legami letti dal server, quelli scaricati solo se offline»):
// stesso formato di --triage ({l, s, r}), di solito i voti sotto MINIMO del secondo giro «più parole». Non entrano nel file
// dell'app (resterebbe enorme): vanno solo nei pezzi del server (mira-srv), dove l'app li chiede enigma per enigma
// (GET /api/affinita/mira/<lingua>/enigma/<id>). Riempiono solo le parole che non hanno già un numero. Più file con virgola.
const fileSoloServer = opz('--solo-server');
// il nuovo giudizio cambia il numero solo se è molto diverso (25 punti o più, o «nessun legame»): così le coppie giuste
// restano UGUALI in tutte le lingue e cambiano solo quelle sbagliate
const RIGIUDICA_SOGLIA = 25;
const fileServer = opz('--server'); // parole nuove (parole_nuove.mjs / mira_parole.py vicine): {l, w, it, alt}
const [filePunteggi] = arg;
const P = [0.542, 0.385, 0.010, 0.063];
// 14/12/2026 Andrei: «trova l'errore delle vecchie affinità e cancellale». In italiano le parole che Mira non ha giudicato
// per un enigma NON prendono più il vecchio motore (archivio 30/30/25/10/5): scala 0. Nelle altre lingue il ripiego resta
// quello dei vettori della lingua (× 0,3, massimo 30%), che non è il vecchio archivio, finché Mira non le giudica.
export const SCALA = { it: 0, en: 0, es: 0, pt: 0, fr: 0, de: 0 }, TETTO = 30;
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
// traduzioni in più (mira_ricontrollo.py traduzioni.jsonl: {w, t: {en, es, …}}): --traduzioni-extra file.jsonl
const fileTradExtra = opz('--traduzioni-extra');
if (fileTradExtra) for (const r of readFileSync(fileTradExtra, 'utf8').split('\n')) if (r.trim()) {
  const d = JSON.parse(r);
  for (const [l, f] of Object.entries(d.t || {})) { traduzioni[l] ||= {}; if (f && !traduzioni[l][d.w]) traduzioni[l][d.w] = f; }
}
const ritradotte = {}; // l -> Map(parola straniera -> parola italiana)
if (fileRitradotte) for (const r of readFileSync(fileRitradotte, 'utf8').split('\n')) if (r.trim()) {
  const d = JSON.parse(r), it = String(d.it || '').toLowerCase().trim();
  if (/^[a-zàèéìíòóùú']{2,30}$/.test(it)) (ritradotte[d.l] ||= new Map()).set(String(d.f).toLowerCase().trim(), it);
}

const dati = A + 'apps/gioco/assets/dati/';
const pulisci = (x) => String(x || '').toLowerCase().normalize('NFC').replace(/[’`]/g, "'").replace(/\s+/g, ' ').trim();
const vocabolari = { it: new Set([...readFileSync(dati + 'vocabolario.txt', 'utf8').split('\n'), ...JSON.parse(readFileSync(A + 'data/affinita/extra.json'))]) };
for (const l of LINGUE.slice(1)) vocabolari[l] = new Set(readFileSync(A + 'data/motore/' + l + '/vocabolario.txt', 'utf8').split('\n'));
// parole nuove: fuori dal vocabolario, con l'equivalente che il gioco conosce (rucola → insalata) e, per le
// lingue straniere, la traduzione italiana da cui prendono il punteggio (stesso numero in tutte le lingue)
const nuove = Object.fromEntries(LINGUE.map(l => [l, {}])), nuoveIt = Object.fromEntries(LINGUE.map(l => [l, {}]));
const senzaEquivalente = Object.fromEntries(LINGUE.map(l => [l, 0]));
if (fileVicine) for (const r of fileVicine.split(',').flatMap((fv) => readFileSync(fv, 'utf8').split('\n'))) if (r.trim()) {
  const d = JSON.parse(r), w = pulisci(d.w);
  if (!vocabolari[d.l] || vocabolari[d.l].has(w) || nuove[d.l][w]) continue;
  if (d.valida === false) { senzaEquivalente[d.l]++; continue; } // refuso o parola di un'altra lingua (lo dice Mira)
  const eq = (d.alt || []).map(pulisci).find(a => a !== w && vocabolari[d.l].has(a));
  if (!eq) { senzaEquivalente[d.l]++; continue; }
  nuove[d.l][w] = eq; if (d.l !== 'it' && d.it) nuoveIt[d.l][w] = pulisci(d.it);
}
const conosce = (l, w) => vocabolari[l].has(w) || w in nuove[l];

// ---- controlli automatici (14/12/2026, regola di Andrei: niente correzioni parola per parola, solo regole per tutto
// l'archivio e per le soluzioni future). Vedi LEGGIMI.md «Controlli automatici».
// Vettori di ogni lingua (int8, 150 dimensioni, stesso ordine del vocabolario): servono solo ai controlli.
const vettori = {};
function vettoriDi(l) {
  if (vettori[l]) return vettori[l];
  let voc, v;
  if (l === 'it') {
    const base = readFileSync(dati + 'vocabolario.txt', 'utf8').split('\n'), ex = JSON.parse(readFileSync(A + 'data/affinita/extra.json'));
    const vb = new Int8Array(readFileSync(dati + 'vettori.bin')), ve = new Int8Array(readFileSync(A + 'data/affinita/vettori-extra.bin'));
    const nb = vb.length / 150, ne = Math.min(ex.length, ve.length / 150);
    voc = [...base.slice(0, nb), ...ex.slice(0, ne)]; v = new Int8Array((nb + ne) * 150); v.set(vb); v.set(ve.subarray(0, ne * 150), nb * 150);
  } else {
    v = new Int8Array(readFileSync(A + 'data/motore/' + l + '/vettori.bin'));
    voc = readFileSync(A + 'data/motore/' + l + '/vocabolario.txt', 'utf8').split('\n').slice(0, v.length / 150);
  }
  const indice = new Map(), norme = new Float32Array(voc.length);
  voc.forEach((w, i) => { if (w && !indice.has(w)) indice.set(w, i); let q = 0; for (let k = 0; k < 150; k++) q += v[i * 150 + k] ** 2; norme[i] = Math.sqrt(q); });
  return (vettori[l] = { indice, v, norme });
}
/** Somiglianza dei vettori (coseno) tra due parole della lingua, o null se una manca. */
function somiglianza(l, a, b) {
  const m = vettoriDi(l), i = m.indice.get(a), j = m.indice.get(b);
  if (i === undefined || j === undefined || !m.norme[i] || !m.norme[j]) return null;
  let q = 0; for (let k = 0; k < 150; k++) q += m.v[i * 150 + k] * m.v[j * 150 + k];
  return q / (m.norme[i] * m.norme[j]);
}
// Parole vuote (articoli, preposizioni, congiunzioni, pronomi, ausiliari) e codici di lingua: Mira a volte «traduce» un nome
// proprio con il codice della lingua («shanghai» → «es», «siede» → «en») o con una parola vuota («ancora» → «encore»,
// «verso» → «toward»). Non hanno mai un'affinità di significato: si tolgono in tutte le lingue.
const VUOTE = Object.fromEntries(Object.entries({
  it: 'il lo la i gli le un uno una di a da in con su per tra fra e o ma se che chi non più già ancora anche come dove quando perché quindi però mentre del dello della dei degli delle al allo alla ai agli alle dal dalla dai nel nello nella nei negli nelle sul sulla sui è sono era essere ho ha hanno avere io tu lui lei noi voi loro mi ti si ci vi ne questo questa quello quella molto poco tutto sempre mai ora',
  en: 'the a an of to in on at by for with from and or but if not no as is are was were be been am do does did have has had i you he she it we they me him her us them this that these those there here very more most much so too also again still toward towards into onto over under then than when where why how what which who will would can could should shall may might must just only',
  es: 'el la lo los las un una unos unas de a en con por para sin sobre entre y e o u pero si no que como cuando donde muy más menos ya aún también es son era ser estar está están fue he ha han yo tú él ella nosotros ellos me te se nos le les su sus este esta ese esa aquel del al',
  pt: 'o a os as um uma uns umas de do da dos das em no na nos nas por pelo pela para com sem sobre entre e ou mas se não que como quando onde muito mais menos já ainda também é são era ser estar está foi eu tu ele ela nós eles me te se lhe seu sua este esta esse essa ao aos',
  fr: 'le la les un une des de du au aux à en dans sur sous par pour avec sans entre et ou mais si ne pas que qui comme quand où très plus moins déjà encore aussi est sont était être avoir ai as a ont je tu il elle nous vous ils elles me te se lui leur son sa ses ce cette ces y',
  de: 'der die das den dem des ein eine einer einen einem eines und oder aber wenn nicht kein keine in im an am auf aus bei mit nach von vor zu zum zur über unter durch für gegen ohne um ist sind war waren sein haben hat hatte ich du er sie es wir ihr mich dich sich uns euch sehr mehr noch schon auch wieder immer jetzt hier dort dann muss kann wird werden',
}).map(([l, t]) => [l, new Set([...t.split(' '), ...LINGUE])]));
const vuota = (l, w) => VUOTE[l].has(w) || w.length < 2;
// Forme flesse della stessa parola nelle altre lingue (plurale e simili): prendono lo stesso punteggio.
const SUFFISSI = { en: ['s', 'es'], es: ['s', 'es'], pt: ['s', 'es'], fr: ['s', 'x'], de: ['e', 'en', 'n', 's', 'es'] };
const senzaAccenti = (x) => x.normalize('NFD').replace(/[̀-ͯ]/g, '');
function forme(l, w) {
  const out = new Set();
  for (const s of SUFFISSI[l] || []) {
    out.add(w + s); out.add(senzaAccenti(w) + s);
    if (w.endsWith(s) && w.length - s.length >= 3) out.add(w.slice(0, -s.length));
  }
  if (l === 'en' && w.endsWith('y')) out.add(w.slice(0, -1) + 'ies');
  if (l === 'en' && w.endsWith('ies')) out.add(w.slice(0, -3) + 'y');
  if (l === 'pt' && w.endsWith('ão')) { out.add(w.slice(0, -2) + 'ões'); out.add(w.slice(0, -2) + 'ães'); }
  out.delete(w);
  return [...out].filter((x) => vocabolari[l].has(x) && (somiglianza(l, w, x) ?? 0) >= 0.6);
}
const controlli = { vuote: 0, traduzioniIncoerenti: 0, formeEreditate: 0, formeUguagliate: 0 };
const daRicontrollare = []; // per il passaggio automatico di Mira: { l, id, s, w, it, motivo }
const plurali = new Map();
for (const [a, b] of JSON.parse(readFileSync(dati + 'plurali.json'))) { plurali.set(a, b); plurali.set(b, a); }
const cat = JSON.parse(readFileSync(dati + 'enigmi.json'));
const rev = JSON.parse(readFileSync(A + 'eco/revisione_catalogo.json'));
const lingueEnigmi = JSON.parse(readFileSync(dati + 'enigmi_lingue.json'));
// soluzione italiana -> enigmi (id) e forme esatte
// Taratura del giudizio rapido (14/12, 320 lotti italiani confrontati con 10.954 punteggi già dati coppia per coppia):
// a parità di parola il giudizio rapido dà in media 11 punti meno. Dai 40 in su si porta sulla stessa scala (media dei
// punteggi coppia per coppia per fascia); sotto i 35 resta com'è (legami deboli). Vale uguale in tutte le lingue.
const TARATURA = [[0, 0], [35, 35], [45, 54], [55, 60], [65, 67], [75, 74], [85, 78], [95, 87], [100, 92]];
export function taratura(t) {
  for (let i = 1; i < TARATURA.length; i++) {
    const [x0, y0] = TARATURA[i - 1], [x1, y1] = TARATURA[i];
    if (t <= x1) return y0 + (y1 - y0) * (t - x0) / (x1 - x0);
  }
  return 92;
}
const triage = Object.fromEntries(LINGUE.map(l => [l, new Map()])); // l -> soluzione (nella lingua) -> Map(parola -> 0-100)
for (const fi of fileTriage ? fileTriage.split(',') : []) {
  for (const riga of readFileSync(fi, 'utf8').split('\n')) {
    if (!riga.trim()) continue;
    let d; try { d = JSON.parse(riga); } catch { continue; }
    if (!triage[d.l]) continue;
    const s = pulisci(d.s), m = triage[d.l].get(s) || new Map(); triage[d.l].set(s, m);
    for (const [w, v] of Object.entries(d.r || {})) { const p = pulisci(w), tv = taratura(Math.min(100, Math.max(0, +v || 0))); if (tv > (m.get(p) ?? -1)) m.set(p, tv); }
  }
}
const deboli = Object.fromEntries(LINGUE.map(l => [l, new Map()])); // come triage, solo per i pezzi del server
for (const fi of fileSoloServer ? fileSoloServer.split(',') : []) {
  for (const riga of readFileSync(fi, 'utf8').split('\n')) {
    if (!riga.trim()) continue;
    let d; try { d = JSON.parse(riga); } catch { continue; }
    if (!deboli[d.l]) continue;
    const s = pulisci(d.s), m = deboli[d.l].get(s) || new Map(); deboli[d.l].set(s, m);
    for (const [w, v] of Object.entries(d.r || {})) { const p = pulisci(w), tv = taratura(Math.min(100, Math.max(0, +v || 0))); if (tv > 0 && tv > (m.get(p) ?? -1)) m.set(p, tv); }
  }
}
const rigiudica = Object.fromEntries(LINGUE.map(l => [l, new Map()])); // l -> soluzione -> Map(parola -> 0-100 tarato | 0)
for (const fi of fileRigiudica ? fileRigiudica.split(',') : []) {
  for (const riga of readFileSync(fi, 'utf8').split('\n')) {
    if (!riga.trim()) continue;
    let d; try { d = JSON.parse(riga); } catch { continue; }
    if (!rigiudica[d.l] || !Array.isArray(d.w)) continue;
    const s = pulisci(d.s), m = rigiudica[d.l].get(s) || new Map(); rigiudica[d.l].set(s, m);
    for (const [w, v] of Object.entries(d.r || {})) {
      const n = Math.min(100, Math.max(0, +v || 0));
      m.set(pulisci(w), n <= 0 ? 0 : taratura(n));
    }
  }
}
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
for (const s of triage.it.keys()) if (perParola.has(s) && !punti.has(s)) punti.set(s, new Map());
const conti = { coppie: 0, verificateNo: 0, formeSoluzione: 0, ereditate: 0, fuori: 0, esatte: 0, senzaEnigma: 0 };
const italiano = new Map(); // parola soluzione -> Map(parola -> 0-100, decimali)
const italianoSrv = new Map(); // parola soluzione -> Map(parola -> 0-100): legami deboli solo per il server (--solo-server)
for (const [s, m] of punti) {
  const info = perParola.get(s);
  if (!info) { conti.senzaEnigma++; continue; }
  const ex = info.esatte, voc = vocabolari.it, r = new Map();
  for (let [w, v] of m) {
    if (ex.has(w)) { conti.esatte++; continue; }
    if (!conosce('it', w)) { conti.fuori++; continue; }
    if (vuota('it', w)) { controlli.vuote++; continue; }
    if (no.has(s + '\t' + w)) { v = 5; conti.verificateNo++; }
    r.set(w, v);
  }
  // giudizio rapido di Mira: solo le parole che non hanno già un punteggio coppia per coppia
  for (const [w, v] of triage.it.get(s) || []) {
    if (r.has(w) || ex.has(w) || w === s || !conosce('it', w) || vuota('it', w) || no.has(s + '\t' + w)) continue;
    r.set(w, v); controlli.triage = (controlli.triage || 0) + 1;
  }
  for (const [w, v] of rigiudica.it.get(s) || []) {
    if (!r.has(w) || (v > 0 && Math.abs(v - r.get(w)) < RIGIUDICA_SOGLIA)) continue; // giudizio simile: resta il numero di prima
    if (v > 0) r.set(w, v); else r.delete(w);
    controlli.rigiudicate = (controlli.rigiudicate || 0) + 1; if (v <= 0) controlli.rigiudicateTolte = (controlli.rigiudicateTolte || 0) + 1;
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
  const xs = new Map();
  for (const [w, v] of deboli.it.get(s) || []) {
    if (r.has(w) || ex.has(w) || w === s || !conosce('it', w) || vuota('it', w) || no.has(s + '\t' + w)) continue;
    xs.set(w, v);
  }
  if (xs.size) italianoSrv.set(s, xs);
}

// ---- le 6 lingue: stessi numeri per le stesse coppie
const cent = (v) => Math.min(9999, Math.max(0, Math.round(v * 100)));
const uscite = Object.fromEntries(LINGUE.map(l => [l, {}]));
const soloServer = Object.fromEntries(LINGUE.map(l => [l, {}])); // l -> id -> { parola: centesimi } in più nei pezzi del server
const contiServer = Object.fromEntries(LINGUE.map(l => [l, 0]));
const origini = Object.fromEntries(LINGUE.map(l => [l, {}])); // per le prove: parola tradotta -> parola italiana
const copertura = Object.fromEntries(LINGUE.slice(1).map(l => [l, { coppie: 0, tradotte: 0, soluzioniOk: 0, soluzioniTot: 0 }]));
for (const [s, r] of [...italiano].sort((a, b) => a[0] < b[0] ? -1 : 1)) {
  for (const id of [...perParola.get(s).ids].sort()) {
    const o = {}; for (const [w, v] of [...r].sort((a, b) => b[1] - a[1])) o[w] = cent(v);
    uscite.it[id] = o;
    const xs = italianoSrv.get(s);
    if (xs) { const q = {}; for (const [w, v] of [...xs].sort((a, b) => b[1] - a[1])) q[w] = cent(v); soloServer.it[id] = q; contiServer.it += xs.size; }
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
        if (vuota(l, f)) { controlli.vuote++; continue; }
        // controllo di coerenza tra lingue: se in italiano la coppia è vicina nei vettori ma nella lingua tradotta la parola
        // non c'entra per niente con la soluzione (es. frangente → «bulb» per trattore), la traduzione è sbagliata o è un
        // omonimo: il numero NON passa a questa lingua (resta il ripiego, ≤ 30%) e la coppia va al ricontrollo di Mira.
        const sf = pulisci((el[l].accettate || [])[0]) || pulisci(T[s]), cf = sf ? somiglianza(l, sf, f) : null, ci = somiglianza('it', s, w);
        if (v >= 40 && cf !== null && ci !== null && cf < 0 && ci >= 0.4) {
          controlli.traduzioniIncoerenti++; daRicontrollare.push({ l, id, s, w, f, v: Math.round(v), motivo: 'traduzione' }); continue;
        }
        c.tradotte++;
        if (!(f in x) || x[f] < cent(v)) { x[f] = cent(v); da[f] = w; }
      }
      // parole straniere tradotte in italiano da Mira: stesso numero della parola italiana (stessi controlli)
      for (const [f, wi] of ritradotte[l] || []) {
        if (f in x || acc.has(f) || !conosce(l, f) || vuota(l, f) || !r.has(wi) || wi === s) continue;
        const v = r.get(wi), sf = pulisci((el[l].accettate || [])[0]), cf = sf ? somiglianza(l, sf, f) : null, ci = somiglianza('it', s, wi);
        if (v >= 40 && cf !== null && ci !== null && cf < 0 && ci >= 0.4) { controlli.traduzioniIncoerenti++; continue; }
        x[f] = cent(v); da[f] = wi; controlli.ritradotte = (controlli.ritradotte || 0) + 1;
      }
      // giudizio rapido di Mira nella lingua stessa (soluzione = prima risposta accettata): riempie le parole che la
      // traduzione non copre. Nessuna origine italiana: è un giudizio diretto (origine vuota).
      for (const [f, v] of triage[l].get(pulisci((el[l].accettate || [])[0])) || []) {
        if (f in x || acc.has(f) || !conosce(l, f) || vuota(l, f)) continue;
        x[f] = cent(v); da[f] = ''; controlli.triageEstero = (controlli.triageEstero || 0) + 1;
      }
      // forme flesse (plurale/singolare) della stessa parola: stesso punteggio, il più alto, con la stessa origine italiana
      for (const f of Object.keys(x).sort((a, b) => x[b] - x[a])) {
        for (const g of forme(l, f)) {
          if (acc.has(g)) continue;
          if (!(g in x)) { x[g] = x[f]; da[g] = da[f]; controlli.formeEreditate++; }
          else if (x[g] < x[f]) { x[g] = x[f]; da[g] = da[f]; controlli.formeUguagliate++; }
        }
      }
      // nuovo giudizio di Mira sui punteggi sospetti di questa lingua: sostituisce quello vecchio (anche le forme flesse)
      for (const [f, v] of rigiudica[l].get(pulisci((el[l].accettate || [])[0])) || []) {
        if (!(f in x) || (v > 0 && Math.abs(cent(v) - x[f]) < RIGIUDICA_SOGLIA * 100)) continue;
        const vecchio = x[f], gruppo = [f, ...forme(l, f).filter((g) => g in x && x[g] === vecchio && da[g] === da[f])];
        for (const g of gruppo) { if (v > 0) { x[g] = cent(v); da[g] = ''; } else { delete x[g]; delete da[g]; } }
        controlli.rigiudicate = (controlli.rigiudicate || 0) + 1; if (v <= 0) controlli.rigiudicateTolte = (controlli.rigiudicateTolte || 0) + 1;
      }
      // parole nuove straniere: stesso punteggio della loro traduzione italiana, se Mira l'ha giudicata
      for (const [f, wi] of Object.entries(nuoveIt[l])) {
        if (acc.has(f) || !r.has(wi)) continue;
        const v = cent(r.get(wi));
        if (!(f in x) || x[f] < v) { x[f] = v; da[f] = wi; }
      }
      // legami deboli solo per il server, nella lingua stessa: solo parole senza numero
      const q = {};
      for (const [f, v] of deboli[l].get(pulisci((el[l].accettate || [])[0])) || []) {
        if (f in x || acc.has(f) || !conosce(l, f) || vuota(l, f)) continue;
        q[f] = cent(v);
      }
      const kq = Object.keys(q);
      if (kq.length) { soloServer[l][id] = Object.fromEntries(Object.entries(q).sort((a, b) => b[1] - a[1])); contiServer[l] += kq.length; }
      uscite[l][id] = Object.fromEntries(Object.entries(x).sort((a, b) => b[1] - a[1]));
      origini[l][id] = da;
    }
  }
}
// una sola versione per tutte le lingue: cambia se cambia anche solo una lingua
// JSON a pezzi (19/12/2026: con il secondo giro «più parole» una lingua supera il limite di lunghezza di una stringa di V8):
// stessi byte di JSON.stringify, ma gli oggetti fino a «livelli» di profondità sono scritti voce per voce.
function* jsonPezzi(v, livelli) {
  if (livelli <= 0 || v === null || typeof v !== 'object' || Array.isArray(v)) { yield JSON.stringify(v); return; }
  yield '{'; let primo = true;
  for (const [k, x] of Object.entries(v)) {
    if (x === undefined || typeof x === 'function') continue;
    yield (primo ? '' : ',') + JSON.stringify(k) + ':'; primo = false; yield* jsonPezzi(x, livelli - 1);
  }
  yield '}';
}
const jsonBuffer = (v, livelli) => Buffer.concat(Array.from(jsonPezzi(v, livelli), (t) => Buffer.from(t)));
const versione = (() => { const h = createHash('sha256'); h.update('['); for (const t of jsonPezzi(uscite, 3)) h.update(t); h.update(','); h.update(JSON.stringify(nuove));
  if (fileSoloServer) { h.update(',solo-server:'); for (const t of jsonPezzi(soloServer, 3)) h.update(t); } h.update(']'); return h.digest('hex').slice(0, 12); })();
for (const l of LINGUE) {
  const file = { formato: 1, versione, lingua: l, scala: SCALA[l], tetto: TETTO,
    nota: 'Punteggi di affinità dati da Mira (centesimi), uguali in tutte le lingue. Vedi strumenti/affinita_mira/LEGGIMI.md.', soluzioni: uscite[l],
    nuove: nuove[l], // parola fuori vocabolario → equivalente conosciuto (vale come lui dove Mira non l'ha giudicata)
  };
  writeFileSync(uscita + 'mira-' + l + '.json.gz', gzipSync(jsonBuffer(file, 3), { level: 9 }));
  // origine (da quale parola italiana viene ogni punteggio): solo per prove e strumenti, in un file a parte
  // (14/12 sera: dentro il file dell'app ne raddoppiava la memoria sul telefono)
  if (l !== 'it') writeFileSync(uscita + 'mira-' + l + '.origine.json.gz', gzipSync(jsonBuffer({ versione, lingua: l, origine: origini[l] }, 3), { level: 9 }));
  // file del server: testa + PARTI_MIRA pezzi, ogni enigma una stringa (eco/affinita_mira.js; il server non legge mai il file intero)
  const srv = uscita + 'mira-srv/' + l + '/';
  rmSync(srv, { recursive: true, force: true }); mkdirSync(srv, { recursive: true });
  writeFileSync(srv + 'testa.json', JSON.stringify({ formato: 1, versione, lingua: l, scala: SCALA[l], tetto: TETTO, parti: PARTI_MIRA, nuove: nuove[l] }));
  const parti = Array.from({ length: PARTI_MIRA }, () => ({}));
  // nei pezzi del server: tutti i legami del file dell'app + quelli deboli (--solo-server), in ordine dal più alto
  for (const [id, parole] of Object.entries(uscite[l])) {
    const q = soloServer[l][id];
    parti[parteMira(id)][id] = righeMira(q ? Object.fromEntries(Object.entries({ ...parole, ...q }).sort((a, b) => b[1] - a[1])) : parole);
  }
  parti.forEach((x, n) => writeFileSync(srv + 'p' + n + '.json.gz', gzipSync(JSON.stringify(x), { level: 9 })));
}
console.log(`versione ${versione}; italiano: ${Object.keys(uscite.it).length} enigmi, ${conti.coppie} coppie. Verificate «no» (al 5%): ${conti.verificateNo}; ` +
  `forme della soluzione al 99%: ${conti.formeSoluzione}; forme ereditate: ${conti.ereditate}; tolte forme esatte: ${conti.esatte}; fuori vocabolario: ${conti.fuori}; soluzioni senza enigma: ${conti.senzaEnigma}.`);
console.log('parole nuove con equivalente: ' + LINGUE.map(l => `${l} ${Object.keys(nuove[l]).length}`).join(', ') +
  '; senza equivalente (scartate): ' + LINGUE.map(l => `${l} ${senzaEquivalente[l]}`).join(', '));
console.log(`controlli automatici: parole vuote tolte ${controlli.vuote}; traduzioni incoerenti non passate ${controlli.traduzioniIncoerenti}; ` +
  `forme flesse ereditate ${controlli.formeEreditate}, uguagliate ${controlli.formeUguagliate}; parole straniere dalle ritradotte ${controlli.ritradotte || 0}; ` +
  `giudizio rapido di Mira: italiano ${controlli.triage || 0}, altre lingue ${controlli.triageEstero || 0}; ` +
  `rigiudicate ${controlli.rigiudicate || 0} (tolte ${controlli.rigiudicateTolte || 0})`);
if (fileSoloServer) console.log('legami solo sul server (deboli): ' + LINGUE.map(l => `${l} ${contiServer[l]}`).join(', '));
const fileRicontrollo = opz('--ricontrollo') || process.env.RICONTROLLO;
if (fileRicontrollo) writeFileSync(fileRicontrollo, daRicontrollare.map((r) => JSON.stringify(r)).join('\n') + '\n');
for (const [l, c] of Object.entries(copertura)) console.log(`${l}: ${Object.keys(uscite[l]).length} enigmi, coppie tradotte nel vocabolario ${c.tradotte}/${c.coppie}` +
  (c.coppie ? ` (${(100 * c.tradotte / c.coppie).toFixed(1)}%)` : '') + `, soluzioni tradotte come negli enigmi ${c.soluzioniOk}/${c.soluzioniTot}` + (c.soluzioniTot ? ` (${(100 * c.soluzioniOk / c.soluzioniTot).toFixed(1)}%)` : ''));
