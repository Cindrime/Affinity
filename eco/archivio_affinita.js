// L'archivio delle percentuali (affinita.bin) scaricato dall'app (13/12/2026).
// Prima stava solo nella build: ogni ritocco alle affinità voleva una build iOS. Ora l'app chiede
// GET /api/affinita/archivio (manifesto: versione, firma del vocabolario, misure e CRC) e, se la versione
// è diversa da quella che ha, scarica le parti da GET /api/affinita/archivio/<versione>/<0|1|motivi>.
// I file sono quelli che strumenti/web/prepara.mjs mette tra gli asset a ogni deploy del Worker
// (dalla stessa apps/gioco/assets/dati/affinita.bin, rigenerata con strumenti/prepara_percentuali.mjs).
import { pesi4, versioneRighe, punteggiMira } from './affinita.js';
// Con i punteggi di Mira (data/affinita/mira.json.gz) prepara.mjs mette anche una seconda versione
// dell'archivio (affinita-mira.bin.*): si serve quella finché l'interruttore «Affinità di Mira» è acceso.
// Spento → il manifesto torna quello della build e l'app rimette da sola l'archivio incluso.

const BASE = '/gioco/assets/assets/dati/';
const FILE = {
  base: { manifesto: 'affinita-archivio.json', 0: 'affinita.bin.0', 1: 'affinita.bin.1', motivi: 'motivi_affinita.gz' },
  mira: { manifesto: 'affinita-archivio-mira.json', 0: 'affinita-mira.bin.0', 1: 'affinita-mira.bin.1', motivi: 'motivi_affinita.gz' },
};

const cacheManifesti = new WeakMap(); // ASSETS → Map(tipo → Promise del manifesto)
async function leggiManifesto(env, tipo = 'base') {
  if (!cacheManifesti.has(env.ASSETS)) cacheManifesti.set(env.ASSETS, new Map());
  const manifesti = cacheManifesti.get(env.ASSETS);
  if (!manifesti.has(tipo)) {
    manifesti.set(tipo, (async () => {
      const r = await env.ASSETS.fetch(new Request('https://affinity.invalid' + BASE + FILE[tipo].manifesto));
      if (!r.ok) throw Error('Manifesto archivio non disponibile');
      const m = await r.json();
      if (m?.formato !== 1 || typeof m.versione !== 'string' || !Array.isArray(m.parti)) throw Error('Manifesto archivio non valido');
      return m;
    })().catch((e) => { manifesti.delete(tipo); throw e; }));
  }
  return manifesti.get(tipo);
}

// Quale archivio servire: quello con Mira se l'interruttore è acceso e i file ci sono, altrimenti quello della build.
async function scelto(env) {
  const base = await leggiManifesto(env, 'base');
  const mira = await punteggiMira(env);
  if (mira && mira.firma === base.firma) {
    try {
      const m = await leggiManifesto(env, 'mira');
      if (m.mira === mira.versione && m.firma === base.firma) return { m, tipo: 'mira', mira };
    } catch { /* senza la variante resta l'archivio della build */ }
  }
  return { m: base, tipo: 'base', mira: null };
}

export { versioneRighe };

export async function archivioHttp(req, env, percorso) {
  if (req.method !== 'GET' && req.method !== 'HEAD') return new Response(null, { status: 405 });
  let m, tipo, mira;
  try { ({ m, tipo, mira } = await scelto(env)); } catch {
    return new Response(null, { status: 503, headers: { 'retry-after': '300' } });
  }
  if (percorso === '/api/affinita/archivio') {
    // pesiServer ≠ pesi: il Worker usa altri pesi rispetto all'archivio (rigeneralo con gli stessi).
    const pesiServer = pesi4(env);
    return Response.json({ ...m, righe: versioneRighe(m.firma, env, mira), mira: mira ? mira.versione : null, pesiServer, allineato: JSON.stringify(pesiServer) === JSON.stringify(m.pesi ?? null) },
      { headers: { 'cache-control': 'public, max-age=300' } });
  }
  const x = /^\/api\/affinita\/archivio\/([0-9a-f]{8}-\d+)\/(0|1|motivi)$/.exec(percorso);
  // una versione vecchia non si serve: l'app non deve mai attaccare parti di versioni diverse
  if (!x || x[1] !== m.versione || (x[2] !== 'motivi' && !m.parti[+x[2]])) return new Response('non trovato', { status: 404 });
  const r = await env.ASSETS.fetch(new Request('https://affinity.invalid' + BASE + FILE[tipo][x[2]]));
  if (!r.ok) return new Response('non trovato', { status: 404 });
  const atteso = x[2] === 'motivi' ? m.motivi : m.parti[+x[2]];
  return new Response(req.method === 'HEAD' ? null : r.body, { headers: {
    'content-type': 'application/octet-stream',
    'x-affinity-crc': atteso.crc,
    'cache-control': 'public, max-age=31536000, immutable',
  } });
}
