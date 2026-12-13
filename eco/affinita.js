// Unità del risultato: centesimi di punto percentuale. Il 100% è gestito
// separatamente con le forme esatte, prima di consultare questa scala.
export function centesimi(contesto, relazione, categoria, semantica, neurale) {
  const totale = 30 * contesto + 30 * relazione + 25 * categoria + 10 * semantica + 5 * neurale;
  return Math.min(9999, Math.max(0, Math.round(totale)));
}

// Impostare solo come segreto Worker. Un valore non valido lascia attivo il
// funzionamento precedente finché il passaggio non viene verificato.
export function taraturaPrivata(env) {
  const campi = env.AFFINITY_TARATURA_PRIVATA?.split(",").map(x=>Number(x.trim()));
  if (campi?.length !== 5 || campi.some(x=>!Number.isFinite(x) || x <= 0) ||
      Math.abs(campi.reduce((a,b)=>a+b,0)-100) > 1e-8 ||
      campi.join(",") === "30,30,25,10,5") return null;
  return campi;
}

export const percorsoDati = '/apps/gioco/assets/dati/';

export function indicizza(vocabolario, extra, base, extraVettori) {
  const parole = [...vocabolario.split('\n'), ...extra];
  // 300 per i vecchi vettori italiani, 150 per quelli addestrati da noi: si ricava dai file.
  const dimensioni = Math.round((base.length + extraVettori.length) / parole.length);
  const vettori = new Int8Array(base.length + extraVettori.length);
  vettori.set(base);
  vettori.set(extraVettori, base.length);
  if (vettori.length !== parole.length * dimensioni) throw Error('Vocabolario e vettori incompatibili');
  const indice = new Map(parole.map((p, i) => [p, i]));
  const norme = new Float64Array(parole.length);
  for (let i = 0; i < parole.length; i++) {
    let norma = 0;
    for (let k = i * dimensioni; k < (i + 1) * dimensioni; k++) norma += vettori[k] * vettori[k];
    norme[i] = Math.sqrt(norma);
  }
  return { indice, norme, vettori, dimensioni };
}

// ── Modello a 4 pesi (documento «Motore di affinità», 10/12/2026) ─────────────────────────────
// A = wC·C + wR·R + wK·K + wF·F, con C contestuale-semantico, R relazionale, K concettuale,
// F famiglia, tutti da 0 a 100. I quattro criteri NON si stimano a mano: si ricavano sempre dagli
// stessi dati (i 4 byte già preparati per ogni coppia + la posizione nei vettori) con la tabella
// in criteri4(). Le due scale continue (co-occorrenza e vettori) si tarano con
// `node strumenti/affinita_4pesi/calibra.mjs --scrivi`, a seme fisso: stessi file, stessi numeri.
// Spento finché non si imposta la variabile del Worker AFFINITY_PESI_4 (es. "54.2,38.5,1,6.3").
export const TARATURA_4 = Object.freeze({"cooc":[[1,0],[2,0.1],[3,2.9],[4,11.2],[5,22.5],[6,34.1],[7,44.4],[8,53.4],[9,60.7],[10,66.8],[11,71.9],[12,76],[13,79.4],[14,82.3],[15,84.7],[16,86.7],[17,88.4],[18,89.8],[19,91.1],[20,92.1],[21,93],[22,93.8],[23,94.5],[24,95.1],[25,95.6],[26,96.1],[27,96.5],[28,96.8],[29,97.1],[30,97.4],[40,98.9],[50,99.5],[100,100]],"vettori":[[0,85],[2.908,53.4],[4.021,32.4],[5.16,19.4],[6.308,9.8],[7.458,5.6],[8.609,3.3],[9.76,2],[10.8,1],[11.292,0]]});

export const ACCORDO_4 = Object.freeze([[Math.log1p(10000), 1], [Math.log1p(50000), 0.5]]);

// Variabile del Worker: quattro numeri positivi (contesto, relazioni, concetto, famiglia) che
// sommano a 100. Valore assente o non valido: resta il modello di prima.
export function pesi4(env) {
  const campi = env?.AFFINITY_PESI_4?.split(",").map(x=>Number(x.trim()));
  if (campi?.length !== 4 || campi.some(x=>!Number.isFinite(x) || x < 0) ||
      Math.abs(campi.reduce((a,b)=>a+b,0)-100) > 1e-6) return null;
  return campi;
}

// Interpolazione lineare a tratti su punti [x, y] ordinati per x (fuori dai bordi: valore del bordo).
function tratti(punti, x) {
  if (x <= punti[0][0]) return punti[0][1];
  for (let i = 1; i < punti.length; i++) {
    const [a, ya] = punti[i - 1], [b, yb] = punti[i];
    if (x <= b) return ya + (x - a) * (yb - ya) / (b - a);
  }
  return punti[punti.length - 1][1];
}

// I quattro criteri di una coppia. segnali = i 4 byte preparati (contesto, relazione, categoria,
// semantica); posizione = quante parole del vocabolario sono più vicine alla soluzione nei vettori.
// Ogni criterio è il massimo delle sue fonti:
//   co-occorrenza nelle frasi (byte contesto, tarato in percentile) → C e R (legame associativo)
//   relazione tipizzata (WordNet parte/causa/luogo/implica, legami editoriali) → R
//   categoria forte ≥75 (iperonimo 85, stesso gruppo 75, stessa categoria 100) → C, R, K, F
//   categoria debole <75 (stessa macro-area 45) → K, F
//   semantica (sinonimo 100, simile 85, gruppo verbale 70, iperonimo 65, «vedi anche» 45) → C, K
//   vettori (posizione, curva tarata) → C
export function criteri4(segnali, posizione) {
  const contesto = segnali & 255, relazione = (segnali >>> 8) & 255,
    categoria = (segnali >>> 16) & 255, semantica = segnali >>> 24;
  // Accordo fra fonti: se nei vettori la parola è lontanissima dalla soluzione (oltre 10.000 posizioni)
  // la co-occorrenza vale meno, fino a metà oltre 50.000. Così «aveva», «sotto», «verso», che stanno
  // in tante frasi con «cane», non salgono come «guinzaglio».
  const accordo = posizione == null ? 1 : tratti(ACCORDO_4, Math.log1p(posizione));
  const cooc = contesto ? accordo * tratti(TARATURA_4.cooc, contesto) : 0;
  const vettori = posizione == null ? 0 : tratti(TARATURA_4.vettori, Math.log1p(posizione));
  const forte = categoria >= 75 ? categoria : 0;
  return [
    Math.max(cooc, vettori, forte, semantica),
    Math.max(cooc, relazione, forte),
    Math.max(categoria, semantica),
    categoria,
  ];
}

export function centesimi4(criteri, pesi) {
  let totale = 0;
  for (let i = 0; i < 4; i++) totale += criteri[i] * pesi[i];
  return Math.min(9999, Math.max(0, Math.round(totale)));
}

/** Versione delle righe date da /api/affinita/riga: firma del vocabolario + pesi del Worker + punteggi di Mira. */
export function versioneRighe(firma, env, mira = null) {
  const q = pesi4(env);
  return (q ? firma + '-4p' + q.join('_') : firma) + (mira ? '-m' + mira.versione : '');
}

function coseno(modello, target, ipotesi) {
  const { norme, vettori, dimensioni } = modello;
  if (!norme[target] || !norme[ipotesi]) return 0;
  let dot = 0;
  const a = ipotesi * dimensioni, b = target * dimensioni;
  for (let k = 0; k < dimensioni; k++) dot += vettori[a + k] * vettori[b + k];
  return dot / (norme[target] * norme[ipotesi]);
}

// Coseni di tutto il vocabolario con la soluzione, in ordine crescente (per contare le posizioni).
const classifiche = new WeakMap();
export function classifica(modello, target) {
  let perModello = classifiche.get(modello);
  if (!perModello) classifiche.set(modello, perModello = new Map());
  let ordinati = perModello.get(target);
  if (!ordinati) {
    ordinati = new Float64Array(modello.norme.length);
    for (let i = 0; i < ordinati.length; i++) ordinati[i] = i === target || !modello.norme[i] ? -2 : coseno(modello, target, i);
    ordinati.sort();
    if (perModello.size >= 8) perModello.delete(perModello.keys().next().value);
    perModello.set(target, ordinati);
  }
  return ordinati;
}

// Quante parole sono più vicine alla soluzione dell'ipotesi (la soluzione stessa non conta).
export function posizione(ordinati, c) {
  let lo = 0, hi = ordinati.length;
  while (lo < hi) { const m = (lo + hi) >> 1; if (ordinati[m] <= c + 1e-9) lo = m + 1; else hi = m; }
  return ordinati.length - lo;
}

function valutaCoppia(modello, target, ipotesi, segnali, privata, quattro) {
  const c = coseno(modello, target, ipotesi);
  if (quattro) {
    const pos = ipotesi === target || !modello.norme[ipotesi] || !modello.norme[target]
      ? null : posizione(classifica(modello, target), c);
    return centesimi4(criteri4(segnali, pos), quattro);
  }
  const neurale = 100 * Math.max(0, Math.min(1, c));
  const componenti = [segnali & 255, (segnali >>> 8) & 255, (segnali >>> 16) & 255, segnali >>> 24, neurale];
  if (!privata) return centesimi(...componenti);
  return Math.min(9999, Math.max(0, Math.round(componenti.reduce((n,x,i)=>n+x*privata[i],0))));
}

export function rigaPercentuali(modello, parola, evidenze, {quattro = null} = {}) {
  const target = modello.indice.get(parola);
  if (target === undefined) return null;
  const riga = new Uint16Array(modello.norme.length);
  const pesi = new Uint32Array(riga.length);
  for (let i = 0; i < evidenze.length; i += 2) pesi[evidenze[i]] = evidenze[i + 1];
  if (!quattro) {
    for (let i = 0; i < riga.length; i++) riga[i] = valutaCoppia(modello, target, i, pesi[i], null, null);
    return riga;
  }
  // Riga intera col modello a 4 pesi: i coseni si calcolano una volta sola.
  const coseni = new Float64Array(riga.length);
  for (let i = 0; i < riga.length; i++) coseni[i] = i === target || !modello.norme[i] || !modello.norme[target] ? -2 : coseno(modello, target, i);
  const ordinati = Float64Array.from(coseni).sort();
  for (let i = 0; i < riga.length; i++)
    riga[i] = centesimi4(criteri4(pesi[i], coseni[i] < -1 ? null : posizione(ordinati, coseni[i])), quattro);
  return riga;
}

// ── Punteggi di Mira (13/12/2026, strumenti/affinita_mira/) ─────────────────────────────────────────
// data/affinita/mira.json.gz: per ogni soluzione le parole giudicate da Mira e il loro punteggio (centesimi).
// Con l'interruttore «Affinità di Mira» acceso (pannello admin › Interruttori, regola funzioni.affinita_mira,
// acceso se non impostato) quelle parole prendono il punteggio di Mira in righe, tornei e archivio del telefono;
// tutte le altre restano col modello di base. Spento = tutto come prima, senza build.
export const CHIAVE_MIRA = 'funzioni.affinita_mira';
const statoMira = new WeakMap(); // ASPETTO → { t, v }: si rilegge al massimo ogni minuto
export async function miraAccesa(env, ora = Date.now()) {
  if (!env?.ASPETTO) return true; // senza il Durable Object dell'aspetto vale il predefinito (acceso)
  const c = statoMira.get(env.ASPETTO);
  if (c && ora - c.t < 60000) return c.v;
  let v = true;
  try {
    const r = await env.ASPETTO.get(env.ASPETTO.idFromName('aspetto')).fetch(new Request('https://x/manifesto'));
    const x = r.ok ? (await r.json())?.regole?.[CHIAVE_MIRA] : null;
    const valida = x && typeof x === 'object' && (!x.dal || Date.parse(x.dal) <= ora) && (!x.al || Date.parse(x.al) > ora);
    if (valida && typeof x.valore === 'boolean') v = x.valore;
  } catch { /* si tiene il predefinito */ }
  statoMira.set(env.ASPETTO, { t: ora, v });
  return v;
}

const miraDati = new WeakMap(); // ASSETS → Promise dei punteggi
/** I punteggi di Mira, o null se l'interruttore è spento o il file non c'è. */
export async function punteggiMira(env) {
  if (!(await miraAccesa(env))) return null;
  if (!miraDati.has(env.ASSETS)) {
    miraDati.set(env.ASSETS, (async () => {
      const r = await env.ASSETS.fetch(new Request('https://affinity.invalid/data/affinita/mira.json.gz'));
      if (!r.ok) return null;
      const blob = new Uint8Array(await r.arrayBuffer());
      const corpo = blob[0] === 31 && blob[1] === 139 ? new Response(new Response(blob).body.pipeThrough(new DecompressionStream('gzip'))) : new Response(blob);
      const j = await corpo.json();
      return j?.formato === 1 && j.soluzioni ? j : null;
    })().catch(() => { miraDati.delete(env.ASSETS); return null; }));
  }
  return miraDati.get(env.ASSETS);
}

async function asset(env, path) {
  const r = await env.ASSETS.fetch(new Request(new URL(path, 'https://affinity.invalid')));
  if (!r.ok) throw Error('Dati del modello non disponibili');
  return r;
}

const modelli = new WeakMap();
function carica(env) {
  if (modelli.has(env.ASSETS)) return modelli.get(env.ASSETS);
  const richiesta = (async () => {
    const [voc, extra, vet, supplemento, versione] = await Promise.all([
      asset(env, percorsoDati + 'vocabolario.txt').then(r => r.text()),
      asset(env, '/data/affinita/extra.json').then(r => r.json()),
      asset(env, percorsoDati + 'vettori.bin').then(r => r.arrayBuffer()),
      asset(env, '/data/affinita/vettori-extra.bin').then(r => r.arrayBuffer()),
      asset(env, '/data/affinita/versione.json').then(r => r.json()),
    ]);
    return { modello: indicizza(voc, extra, new Int8Array(vet), new Int8Array(supplemento)), firma: versione.firma, frammenti: new Map() };
  })().catch(e => { modelli.delete(env.ASSETS); throw e; });
  modelli.set(env.ASSETS, richiesta);
  return richiesta;
}

async function evidenzePer(env, archivio, id, parola) {
  const shard = id % 64;
  if (!archivio.frammenti.has(shard)) {
    const file = await asset(env, '/data/affinita/' + shard + '.gz');
    const blob = new Uint8Array(await file.arrayBuffer());
    const raw = new Response(blob);
    const json = blob[0] === 31 && blob[1] === 139 ? new Response(raw.body.pipeThrough(new DecompressionStream('gzip'))) : raw;
    const dati = await json.json();
    if (archivio.frammenti.size >= 4) archivio.frammenti.delete(archivio.frammenti.keys().next().value);
    archivio.frammenti.set(shard, dati);
  }
  return archivio.frammenti.get(shard)[parola] || [];
}

// I tornei tengono la soluzione sul server e restituiscono solo la percentuale del tentativo.
export async function percentualeTorneo(env, parola, tentativo, {obbligatoria = false} = {}) {
  try {
    const archivio = await carica(env);
    const a = archivio.modello.indice.get(parola), b = archivio.modello.indice.get(tentativo);
    if (a === undefined || b === undefined) return null;
    const riga = await evidenzePer(env, archivio, a, parola);
    let segnali = 0;
    for (let i = 0; i < riga.length; i += 2) if (riga[i] === b) { segnali = riga[i + 1]; break; }
    const mira = await punteggiMira(env);
    if (mira && mira.firma === archivio.firma) {
      const v = mira.soluzioni[parola]?.[tentativo];
      if (v !== undefined) return v / 100;
    }
    return valutaCoppia(archivio.modello, a, b, segnali, taraturaPrivata(env), pesi4(env)) / 100;
  } catch (errore) {
    if (obbligatoria) throw errore;
    return null;
  }
}

export async function percentualiHttp(req, env) {
  if (req.method !== 'GET') return new Response(null, {status: 405, headers: {allow: 'GET'}});
  const url = new URL(req.url);
  const parola = (url.searchParams.get('parola') || '').trim().toLowerCase();
  if (!parola || parola.length > 64) return new Response(null, {status: 400});
  try {
    const archivio = await carica(env);
    const id = archivio.modello.indice.get(parola);
    if (id === undefined) return new Response(null, {status: 404});
    const cache = globalThis.caches?.default;
    const quattro = pesi4(env);
    const m0 = await punteggiMira(env);
    const mira = m0 && m0.firma === archivio.firma ? m0 : null;
    // Con il modello a 4 pesi o con i punteggi di Mira la riga cambia: la chiave della cache porta anche quelli.
    const versione = versioneRighe(archivio.firma, env, mira);
    const chiave = new Request(new URL('/api/affinita/riga/v1/' + versione + '/' + encodeURIComponent(parola), url.origin));
    const nota = await cache?.match(chiave);
    if (nota) return nota;
    const evidenze = await evidenzePer(env, archivio, id, parola);
    const riga = rigaPercentuali(archivio.modello, parola, evidenze, {quattro});
    if (mira?.soluzioni[parola]) for (const [w, v] of Object.entries(mira.soluzioni[parola])) {
      const i = archivio.modello.indice.get(w);
      if (i !== undefined) riga[i] = v;
    }
    const risposta = new Response(riga.buffer, {headers: {
      'content-type': 'application/octet-stream',
      'x-affinity-vocabolario': archivio.firma,
      // versione delle righe (firma + pesi): l'app la usa nel nome dei file salvati, così un cambio di pesi
      // non lascia sul telefono righe vecchie
      'x-affinity-righe': versione,
      'cache-control': 'public, max-age=86400',
    }});
    if (cache) await cache.put(chiave, risposta.clone());
    return risposta;
  } catch {
    return new Response(null, {status: 503, headers: {'retry-after': '30'}});
  }
}
