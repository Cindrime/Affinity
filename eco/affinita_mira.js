import {testoGioco} from './testi_approvati.js';
// Punteggi di affinità dati da Mira, UGUALI IN TUTTE LE 6 LINGUE (13/12/2026, regola di Andrei:
// «deve essere tutto uniforme in tutte le lingue»).
//
// Mira giudica una volta le coppie italiane (soluzione del catalogo × parole vicine); le stesse coppie
// tradotte parola per parola valgono nelle altre lingue con lo STESSO numero (albero/pino 96 = tree/pine 96
// = árbol/pino 96). I file stanno in data/affinita/mira-<lingua>.json.gz, uno per lingua, tutti con la
// stessa versione: { formato, versione, lingua, scala, soluzioni: { idEnigma: { parola: centesimi } } }.
// Preparati da strumenti/affinita_mira/applica.mjs.
//
// Stesso meccanismo per tutte le lingue:
//   - l'app scarica il file della sua lingua da GET /api/affinita/mira/<lingua> (manifesto: GET /api/affinita/mira)
//     e lo usa sopra il motore di base (archivio in italiano, vettori nelle altre lingue);
//   - i tornei del server usano gli stessi file (percentualeConMira).
// Le parole che Mira non ha giudicato per quell'enigma tengono il motore di base × `scala`, mai oltre `tetto`
// (30% in tutte le lingue)
// (1 in italiano, dove il modello di base le tiene già basse; meno di 1 nelle altre lingue, dove i soli
// vettori danno il 90% anche a parole che somigliano solo nelle lettere).
// Interruttore unico «Affinità di Mira» (pannello admin › Interruttori, regola funzioni.affinita_mira):
// spento = tutte le lingue tornano insieme al motore di prima.

export const CHIAVE_MIRA = 'funzioni.affinita_mira';
export const LINGUE_MIRA = ['it', 'en', 'es', 'pt', 'fr', 'de'];

// Legami letti dal server (19/12/2026, Andrei: «tutti i legami letti dal server; quelli scaricati solo se offline»):
// l'app chiede all'inizio di ogni partita i legami dell'enigma (GET /api/affinita/mira/<lingua>/enigma/<id>), che nei
// pezzi del server sono TUTTI, anche quelli deboli che non entrano nel file del telefono. Interruttore «Legami di
// affinità dal server» (pannello › Interruttori): spento = l'app usa solo il file scaricato.
export const CHIAVE_DAL_SERVER = 'funzioni.affinita_dal_server';

// Stime (29/12/2026): numeri calcolati una volta sola, fuori dal server, imitando i voti di Mira, per le parole che Mira non ha
// mai giudicato (anche composte) e per le soluzioni nuove senza voti. Qui ci sono solo le tabelle pronte: data/affinita/stima/<lingua>/p<n>.json.gz = { soluzione: "\nparola\tcentesimi…" }, con
// n = parteMira(soluzione). La chiave è la SOLUZIONE nella lingua, non l'enigma: un enigma nuovo con una soluzione già
// calcolata ha subito i suoi legami. Nessun modello gira sul server. Un voto di Mira vale sempre più di una stima. Interruttore «Affinità stimate»: spento = solo i voti di Mira.
export const CHIAVE_STIME = 'funzioni.affinita_stime';

const statoRegole = new WeakMap(); // ASPETTO → Map(chiave → { t, v }): si rilegge al massimo ogni minuto
export function miraAccesa(env, ora = Date.now()) { return regolaAccesa(env, CHIAVE_MIRA, ora); }
export async function regolaAccesa(env, chiave, ora = Date.now()) {
  if (!env?.ASPETTO) return true; // senza il Durable Object dell'aspetto vale il predefinito (acceso)
  if (!statoRegole.has(env.ASPETTO)) statoRegole.set(env.ASPETTO, new Map());
  const statoMira = statoRegole.get(env.ASPETTO);
  const c = statoMira.get(chiave);
  if (c && ora - c.t < 60000) return c.v;
  let v = true;
  try {
    const r = await env.ASPETTO.get(env.ASPETTO.idFromName('aspetto')).fetch(new Request('https://x/manifesto'));
    const x = r.ok ? (await r.json())?.regole?.[chiave] : null;
    const valida = x && typeof x === 'object' && (!x.dal || Date.parse(x.dal) <= ora) && (!x.al || Date.parse(x.al) > ora);
    if (valida && typeof x.valore === 'boolean') v = x.valore;
  } catch { /* si tiene il predefinito */ }
  statoMira.set(chiave, { t: ora, v });
  return v;
}

// File per il server (14/12/2026, sera): con le affinità estese (+4.000 parole per soluzione) il file intero di una
// lingua occupa 100-250 MB di memoria una volta letto, oltre il limite di un Worker (errore 1102 già con i file di prima).
// Il server quindi NON legge mai i file interi: usa data/affinita/mira-srv/<lingua>/testa.json (versione, scala, tetto,
// parole nuove) e PARTI_MIRA pezzi p<n>.json.gz, ognuno con alcuni enigmi; per ogni enigma una sola stringa
// "\nparola\tcentesimi\nparola\tcentesimi…" (poca memoria, ricerca con indexOf). Li prepara applica.mjs.
// L'app invece scarica il file intero della sua lingua, passato così com'è (gzip) senza leggerlo.
// 19/12/2026: 128 pezzi (prima 32). Con i legami deboli (solo sul server) ogni enigma ha ~2× parole: con più pezzi ognuno
// resta ~1,5 MB in memoria come prima e la cache (MAX_CACHE pezzi) non si avvicina al limite del Worker.
export const PARTI_MIRA = 128;
export function parteMira(id) {
  let h = 0;
  for (const c of String(id)) h = (Math.imul(h, 31) + c.codePointAt(0)) >>> 0;
  return h % PARTI_MIRA;
}
/** Stringa di un enigma per i pezzi del server: "\nparola\tcentesimi…" (stesso ordine del file dell'app). */
export function righeMira(parole) {
  let s = '';
  for (const [w, v] of Object.entries(parole || {})) if (!/[\t\n]/.test(w)) s += '\n' + w + '\t' + v;
  return s;
}
/** Centesimi di [parola] nella stringa di un enigma, o undefined se Mira non l'ha giudicata. */
export function valoreMira(righe, parola) {
  if (typeof righe !== 'string' || typeof parola !== 'string' || /[\t\n]/.test(parola)) return undefined;
  const k = '\n' + parola + '\t', i = righe.indexOf(k);
  if (i < 0) return undefined;
  const j = i + k.length, e = righe.indexOf('\n', j);
  return Number(righe.slice(j, e < 0 ? righe.length : e));
}

async function leggiAsset(env, percorso) {
  const r = await env.ASSETS.fetch(new Request('https://affinity.invalid' + percorso));
  if (!r.ok) return null;
  const blob = new Uint8Array(await r.arrayBuffer());
  const corpo = blob[0] === 31 && blob[1] === 139 ? new Response(new Response(blob).body.pipeThrough(new DecompressionStream('gzip'))) : new Response(blob);
  return corpo.json();
}
const cache = new WeakMap(); // ASSETS → Map(chiave → Promise), al massimo MAX_CACHE pezzi (i più usati di recente)
const MAX_CACHE = 16; // ~20 MB al massimo (misurato 14/12: 24 pezzi = 28 MB)
function inCache(env, chiave, carica) {
  if (!cache.has(env.ASSETS)) cache.set(env.ASSETS, new Map());
  const m = cache.get(env.ASSETS);
  let p = m.get(chiave);
  if (p) { m.delete(chiave); m.set(chiave, p); return p; }
  p = carica().catch(() => { m.delete(chiave); return null; });
  m.set(chiave, p);
  for (const k of m.keys()) { if (m.size <= MAX_CACHE) break; if (!k.startsWith('testa:')) m.delete(k); }
  return p;
}

/** Testa del file del server per una lingua ({ versione, scala, tetto, nuove }), anche con l'interruttore spento; null se manca. */
export function testaMira(env, lingua) {
  if (!LINGUE_MIRA.includes(lingua) || !env?.ASSETS) return Promise.resolve(null);
  return inCache(env, 'testa:' + lingua, async () => {
    const j = await leggiAsset(env, '/data/affinita/mira-srv/' + lingua + '/testa.json');
    return j?.formato === 1 && j.lingua === lingua && typeof j.versione === 'string' && j.parti === PARTI_MIRA ? j : null;
  });
}
/** Voti di Mira e, sotto, le stime delle parole che Mira non ha giudicato (nessuna parola due volte: vince Mira). */
export function unisciStime(mira, stime) {
  if (typeof stime !== 'string' || !stime) return mira;
  if (typeof mira !== 'string' || !mira) return stime;
  const viste = new Set();
  for (const r of mira.split('\n')) { const t = r.indexOf('\t'); if (t > 0) viste.add(r.slice(0, t)); }
  let s = mira;
  for (const r of stime.split('\n')) { const t = r.indexOf('\t'); if (t > 0 && !viste.has(r.slice(0, t))) s += '\n' + r; }
  return s;
}
const uniti = new WeakMap(); // ASSETS → Map(chiave → stringa unita), solo gli ultimi enigmi giocati
const MAX_UNITI = 24; // ~60-100 KB l'uno
// Il binding interno fornisce solo le stime di gioco, senza cronologia o benchmark.
async function stimeDesktopR15(env, lingua, soluzione) {
  if (!env?.ALLUSIVE_R15 || !(await regolaAccesa(env, "funzioni.affinita_r15"))) return null;
  let timer;
  try {
    const righe = await Promise.race([
      env.ALLUSIVE_R15.righe(lingua, soluzione),
      new Promise(resolve => { timer = setTimeout(() => resolve(null), 1200); })
    ]);
    return typeof righe === "string" && righe ? righe : null;
  } catch {
    return null;
  } finally {
    clearTimeout(timer);
  }
}
export async function righeEnigmaMira(env, lingua, id) {
  const mira = await righeSoloMira(env, lingua, id);
  if (!LINGUE_MIRA.includes(lingua) || typeof id !== "string" || !env?.ASSETS || !(await regolaAccesa(env, CHIAVE_STIME))) return mira;
  const sol = await soluzioneDi(env, lingua, id);
  if (!sol) return mira;
  const n = parteMira(sol);
  const [p, r15] = await Promise.all([
    inCache(env, "s:" + lingua + ":" + n, async () => await leggiAsset(env, "/data/affinita/stima/" + lingua + "/p" + n + ".json.gz") || {}),
    stimeDesktopR15(env, lingua, sol)
  ]);
  const statiche = p && Object.prototype.hasOwnProperty.call(p, sol) ? p[sol] : null;
  if (r15) return unisciStime(unisciStime(mira, r15), statiche);
  if (!statiche) return mira;
  const k = lingua + ":" + id + ":" + sol;
  if (!uniti.has(env.ASSETS)) uniti.set(env.ASSETS, new Map());
  const m = uniti.get(env.ASSETS);
  if (m.has(k)) {
    const v = m.get(k);
    m.delete(k);
    m.set(k, v);
    return v;
  }
  const s = unisciStime(mira, statiche);
  m.set(k, s);
  if (m.size > MAX_UNITI) m.delete(m.keys().next().value);
  return s;
}
const soluzioni = new WeakMap(); // ASSETS → Map(id → { t, v: { lingua: soluzione } }), solo in memoria
const pulita = (x) => String(x ?? '').normalize('NFC').trim().toLowerCase().replaceAll('’', "'");
/** Soluzione di un enigma in una lingua: dal catalogo del gioco (data/affinita/stima/catalogo.json) o dal server. Null se non si sa. */
export async function soluzioneDi(env, lingua, id, ora = Date.now()) {
  const cat = await inCache(env, 'testa:catalogo', async () => (await leggiAsset(env, '/data/affinita/stima/catalogo.json')) || {});
  if (cat && Object.prototype.hasOwnProperty.call(cat, id)) return cat[id][lingua] || null;
  if (!/^aehtra-\d{1,9}$/.test(id) || !env.RACCOLTA) return null;
  if (!soluzioni.has(env.ASSETS)) soluzioni.set(env.ASSETS, new Map());
  const m = soluzioni.get(env.ASSETS), c = m.get(id);
  if (c && ora - c.t < 600e3) return c.v[lingua] || null; // una correzione dell'admin si vede entro 10 minuti
  const v = {};
  try {
    const r = await env.RACCOLTA.get(env.RACCOLTA.idFromName('principale')).fetch(new Request('https://x/api/enigmi-uno?id=' + id));
    if (!r.ok) return null;
    const e = testoGioco((await r.json()).enigma); // la stessa versione rivista che vedono i giocatori: la prima risposta può essere diversa
    if (e?.stato && e.stato !== 'ok') return null; // enigma non ancora approvato: niente aiuti a chi prova gli id
    if (e?.parola) v.it = pulita(e.parola);
    for (const l of LINGUE_MIRA) { const a = e?.lingue?.[l]?.accettate?.[0]; if (l !== 'it' && a) v[l] = pulita(a); }
  } catch { return c ? c.v[lingua] || null : null; }
  m.set(id, { t: ora, v }); if (m.size > 500) m.delete(m.keys().next().value);
  return v[lingua] || null;
}
/** Solo i voti dati da Mira ("\nparola\tcentesimi…"), senza stime; null se Mira non ha giudicato quell'enigma. */
export async function righeSoloMira(env, lingua, id) {
  const t = await testaMira(env, lingua);
  if (!t || typeof id !== 'string') return null;
  const n = parteMira(id);
  const p = await inCache(env, 'p:' + lingua + ':' + t.versione + ':' + n, () => leggiAsset(env, '/data/affinita/mira-srv/' + lingua + '/p' + n + '.json.gz'));
  const s = p && Object.prototype.hasOwnProperty.call(p, id) ? p[id] : null;
  return typeof s === 'string' ? s : null;
}

/** Il file intero di una lingua (quello dell'app), letto: SOLO per prove e strumenti, mai nel server (troppo grande). */
export async function fileMira(env, lingua) {
  if (!LINGUE_MIRA.includes(lingua) || !env?.ASSETS) return null;
  try {
    const j = await leggiAsset(env, '/data/affinita/mira-' + lingua + '.json.gz');
    return j?.formato === 1 && j.lingua === lingua && j.soluzioni && typeof j.versione === 'string' ? j : null;
  } catch { return null; }
}

/** Testa dei punteggi in uso per una lingua: null se l'interruttore è spento o il file manca. */
export async function punteggiMira(env, lingua) {
  if (!(await miraAccesa(env))) return null;
  return testaMira(env, lingua);
}

/**
 * Regola unica (uguale nell'app, Sasd.valuta): se Mira ha giudicato quell'enigma, la parola giudicata
 * prende il suo punteggio e le altre il motore di base × scala; enigmi senza punteggi = motore di base.
 * `base` è la percentuale del motore di base (0-100) o null. `p` = file intero (prove) con `soluzioni`.
 */
export function applica(p, id, parola, base) {
  const s = p?.soluzioni?.[id];
  if (!s) return base;
  const v = s[parola];
  if (v !== undefined) return v / 100;
  return base == null ? null : Math.round(Math.min(base * p.scala, p.tetto ?? 100) * 100) / 100;
}

/** Percentuale per i tornei del server, in qualunque lingua (stessa regola di applica, dai pezzi del server). */
export async function percentualeConMira(env, lingua, id, parola, base) {
  const t = await punteggiMira(env, lingua);
  if (!t) return base;
  const righe = await righeEnigmaMira(env, lingua, id);
  if (righe == null) return base;
  const v = valoreMira(righe, parola);
  if (v !== undefined) return v / 100;
  return base == null ? null : Math.round(Math.min(base * t.scala, t.tetto ?? 100) * 100) / 100;
}

/** true se Mira ha punteggi per l'enigma ma non ha giudicato [parola] (va nella coda «da giudicare»). */
export async function nonGiudicataMira(env, lingua, id, parola) {
  if (!(await punteggiMira(env, lingua))) return false;
  const righe = await righeSoloMira(env, lingua, id);
  return righe != null && valoreMira(righe, parola) === undefined;
}

// Parole nuove (fuori dal vocabolario, es. «rucola»): il file della lingua dà l'equivalente che il gioco conosce
// (rucola → insalata). Se Mira non l'ha giudicata per quell'enigma, vale come il suo equivalente: stessa regola dell'app.
export function equivalenteMira(p, id, parola) {
  const eq = p?.nuove?.[parola];
  if (!eq || eq === parola || p?.soluzioni?.[id]?.[parola] !== undefined) return null;
  return eq;
}
export async function parolaNuovaMira(env, lingua, id, parola) {
  const t = await punteggiMira(env, lingua);
  const eq = t?.nuove?.[parola];
  if (!eq || eq === parola) return null;
  return valoreMira(await righeEnigmaMira(env, lingua, id), parola) === undefined ? eq : null;
}

// GET /api/affinita/mira            → { acceso, versione, lingue }
// GET /api/affinita/mira/<lingua>   → il file della lingua (JSON), solo se acceso
export async function miraHttp(req, env, percorso) {
  if (req.method !== 'GET' && req.method !== 'HEAD') return new Response(null, { status: 405, headers: { allow: 'GET' } });
  const acceso = await miraAccesa(env);
  if (percorso === '/api/affinita/mira') {
    const tutti = await Promise.all(LINGUE_MIRA.map((l) => testaMira(env, l)));
    const versioni = new Set(tutti.map((x) => x?.versione));
    // uniforme: si accende solo se ci sono TUTTE le lingue con la stessa versione
    const pronto = tutti.every(Boolean) && versioni.size === 1;
    return Response.json({ acceso: acceso && pronto, versione: pronto ? tutti[0].versione : null, lingue: pronto ? LINGUE_MIRA : [] },
      { headers: { 'cache-control': 'public, max-age=300' } });
  }
  // legami di un solo enigma, tutti (anche i deboli che il file del telefono non ha): { versione, lingua, id, scala, tetto, righe }
  // righe = "\nparola\tcentesimi…" dal più alto, oppure null se Mira non ha punteggi per quell'enigma
  const en = /^\/api\/affinita\/mira\/([a-z]{2})\/enigma\/([^/]{1,120})$/.exec(percorso);
  if (en) {
    if (!LINGUE_MIRA.includes(en[1])) return new Response('lingua sconosciuta', { status: 404 });
    if (!acceso || !(await regolaAccesa(env, CHIAVE_DAL_SERVER))) return new Response('spento', { status: 404, headers: { 'cache-control': 'no-store' } });
    let id; try { id = decodeURIComponent(en[2]); } catch { return new Response('id non valido', { status: 400 }); }
    const t = await testaMira(env, en[1]);
    if (!t) return new Response('punteggi di Mira mancanti', { status: 404, headers: { 'cache-control': 'no-store' } });
    const righe = await righeEnigmaMira(env, en[1], id);
    return Response.json({ formato: 1, versione: t.versione, lingua: en[1], id, scala: t.scala, tetto: t.tetto, righe },
      { headers: { 'cache-control': 'public, max-age=300' } });
  }
  const x = /^\/api\/affinita\/mira\/([a-z]{2})$/.exec(percorso);
  if (!x || !LINGUE_MIRA.includes(x[1])) return new Response('non trovato: ' + percorso.slice(0, 160), { status: 404 });
  if (!acceso) return new Response('spento', { status: 404 });
  // il file dell'app passa così com'è, compresso: il Worker non lo legge (sarebbe troppo grande per la sua memoria)
  const r = await env.ASSETS.fetch(new Request('https://affinity.invalid/data/affinita/mira-' + x[1] + '.json.gz'));
  if (!r.ok) return new Response('non trovato', { status: 404 });
  const blob = new Uint8Array(await r.arrayBuffer()); // solo byte (8-10 MB), niente lettura del JSON
  const gz = blob[0] === 31 && blob[1] === 139;
  return new Response(blob, { ...(gz ? { encodeBody: 'manual' } : {}),
    headers: { 'content-type': 'application/json; charset=utf-8', ...(gz ? { 'content-encoding': 'gzip' } : {}), 'cache-control': 'public, max-age=300' } });
}
