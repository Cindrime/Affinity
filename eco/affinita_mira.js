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

const file = new WeakMap(); // ASSETS → Map(lingua → Promise del file o null)
/** Il file di una lingua (anche con l'interruttore spento), o null se non c'è. */
export function fileMira(env, lingua) {
  if (!LINGUE_MIRA.includes(lingua) || !env?.ASSETS) return Promise.resolve(null);
  if (!file.has(env.ASSETS)) file.set(env.ASSETS, new Map());
  const m = file.get(env.ASSETS);
  if (!m.has(lingua)) {
    m.set(lingua, (async () => {
      const r = await env.ASSETS.fetch(new Request('https://affinity.invalid/data/affinita/mira-' + lingua + '.json.gz'));
      if (!r.ok) return null;
      const blob = new Uint8Array(await r.arrayBuffer());
      const corpo = blob[0] === 31 && blob[1] === 139 ? new Response(new Response(blob).body.pipeThrough(new DecompressionStream('gzip'))) : new Response(blob);
      const j = await corpo.json();
      return j?.formato === 1 && j.lingua === lingua && j.soluzioni && typeof j.versione === 'string' ? j : null;
    })().catch(() => { m.delete(lingua); return null; }));
  }
  return m.get(lingua);
}

/** I punteggi in uso per una lingua: null se l'interruttore è spento o il file manca. */
export async function punteggiMira(env, lingua) {
  if (!(await miraAccesa(env))) return null;
  return fileMira(env, lingua);
}

/**
 * Regola unica (uguale nell'app, Sasd.valuta): se Mira ha giudicato quell'enigma, la parola giudicata
 * prende il suo punteggio e le altre il motore di base × scala; enigmi senza punteggi = motore di base.
 * `base` è la percentuale del motore di base (0-100) o null.
 */
export function applica(p, id, parola, base) {
  const s = p?.soluzioni?.[id];
  if (!s) return base;
  const v = s[parola];
  if (v !== undefined) return v / 100;
  return base == null ? null : Math.round(Math.min(base * p.scala, p.tetto ?? 100) * 100) / 100;
}

/** Percentuale per i tornei del server, in qualunque lingua. */
export async function percentualeConMira(env, lingua, id, parola, base) {
  return applica(await punteggiMira(env, lingua), id, parola, base);
}

// Parole nuove (fuori dal vocabolario, es. «rucola»): il file della lingua dà l'equivalente che il gioco conosce
// (rucola → insalata). Se Mira non l'ha giudicata per quell'enigma, vale come il suo equivalente: stessa regola dell'app.
export function equivalenteMira(p, id, parola) {
  const eq = p?.nuove?.[parola];
  if (!eq || eq === parola || p?.soluzioni?.[id]?.[parola] !== undefined) return null;
  return eq;
}
export async function parolaNuovaMira(env, lingua, id, parola) {
  return equivalenteMira(await punteggiMira(env, lingua), id, parola);
}

// GET /api/affinita/mira            → { acceso, versione, lingue }
// GET /api/affinita/mira/<lingua>   → il file della lingua (JSON), solo se acceso
export async function miraHttp(req, env, percorso) {
  if (req.method !== 'GET' && req.method !== 'HEAD') return new Response(null, { status: 405, headers: { allow: 'GET' } });
  const acceso = await miraAccesa(env);
  if (percorso === '/api/affinita/mira') {
    const tutti = await Promise.all(LINGUE_MIRA.map((l) => fileMira(env, l)));
    const versioni = new Set(tutti.map((x) => x?.versione));
    // uniforme: si accende solo se ci sono TUTTE le lingue con la stessa versione
    const pronto = tutti.every(Boolean) && versioni.size === 1;
    return Response.json({ acceso: acceso && pronto, versione: pronto ? tutti[0].versione : null, lingue: pronto ? LINGUE_MIRA : [] },
      { headers: { 'cache-control': 'public, max-age=300' } });
  }
  const x = /^\/api\/affinita\/mira\/([a-z]{2})$/.exec(percorso);
  if (!x || !LINGUE_MIRA.includes(x[1])) return new Response('non trovato', { status: 404 });
  if (!acceso) return new Response('spento', { status: 404 });
  const p = await fileMira(env, x[1]);
  if (!p) return new Response('non trovato', { status: 404 });
  return Response.json(p, { headers: { 'cache-control': 'public, max-age=300' } });
}
