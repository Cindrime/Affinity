import {erroreRotta} from './errore_rotta.js';
// Caldo/freddo nelle altre lingue (en, es, pt, fr, de: 7/12/2026).
// I motori (vocabolario.txt + vettori.bin int8, 150 dimensioni) sono addestrati da noi con fastText (MIT)
// su frasi Leipzig (CC BY) e stanno in data/motore/<xx>/: li scarica l'app, e il server li usa per i tornei.
// Stessa formula dell'app (Sasd.percentualeDaVettori): conta quante parole del vocabolario sono più vicine
// alla soluzione del tentativo (r) → 99.9 × (1 − (ln(1+r)/ln(1+N))^1.5).
export const LINGUE_MOTORE = ['en', 'es', 'pt', 'fr', 'de'];

const motori = new Map();
async function carica(env, lingua) {
  if (!motori.has(lingua)) {
    const p = (async () => {
      const leggi = async (f) => {
        const r = await env.ASSETS.fetch(new Request('https://affinity.invalid/data/motore/' + lingua + '/' + f));
        if (!r.ok) throw Error('Motore ' + lingua + ' non disponibile');
        return r;
      };
      const [voc, vet] = await Promise.all([leggi('vocabolario.txt').then(r => r.text()), leggi('vettori.bin').then(r => r.arrayBuffer())]);
      if (!voc.trim() || vet.byteLength !== voc.split('\n').length * 150) throw Error('Dati lingua incompleti');
      return modello(voc, new Int8Array(vet));
    })().catch((e) => { motori.delete(lingua); throw e; });
    motori.set(lingua, p);
  }
  return motori.get(lingua);
}

export function modello(vocabolario, vettori) {
  const parole = vocabolario.split('\n');
  const dim = Math.floor(vettori.length / parole.length);
  const norme = new Float32Array(parole.length);
  for (let i = 0; i < parole.length; i++) {
    let s = 0;
    for (let k = i * dim; k < (i + 1) * dim; k++) s += vettori[k] * vettori[k];
    norme[i] = Math.sqrt(s);
  }
  return { indice: new Map(parole.map((p, i) => [p, i])), vettori, norme, dim, classifiche: new Map() };
}

const pulisci = (x) => String(x || '').toLowerCase().normalize('NFC').replace(/[’`]/g, "'").replace(/\s+/g, ' ').trim();

function vettore(m, parola) {
  const p = pulisci(parola);
  const parti = m.indice.has(p) ? [p] : p.split(/[\s-]+/).filter((x) => x.length >= 2);
  const ids = parti.map((x) => m.indice.get(x)).filter((i) => i !== undefined && m.norme[i] > 0);
  if (!ids.length) return null;
  const v = new Float32Array(m.dim);
  for (const i of ids) for (let k = 0; k < m.dim; k++) v[k] += m.vettori[i * m.dim + k] / m.norme[i];
  let n = 0; for (let k = 0; k < m.dim; k++) n += v[k] * v[k];
  n = Math.sqrt(n); if (!n) return null;
  for (let k = 0; k < m.dim; k++) v[k] /= n;
  return v;
}

export const percentualeDaPosizione = (r, n) => Math.round(99.9 * (1 - Math.pow(Math.min(1, Math.max(0, Math.log(1 + r) / Math.log(1 + n))), 1.5)) * 100) / 100;

export function percentualeModello(m, soluzione, tentativo) {
  const t = vettore(m, soluzione), g = vettore(m, tentativo);
  if (!t || !g) return null;
  let ordinate = m.classifiche.get(soluzione);
  if (!ordinate) {
    ordinate = new Float32Array(m.norme.length);
    for (let i = 0; i < ordinate.length; i++) {
      if (!m.norme[i]) { ordinate[i] = -1; continue; }
      let s = 0; const o = i * m.dim;
      for (let k = 0; k < m.dim; k++) s += t[k] * m.vettori[o + k];
      ordinate[i] = s / m.norme[i];
    }
    ordinate.sort();
    if (m.classifiche.size > 20) m.classifiche.delete(m.classifiche.keys().next().value);
    m.classifiche.set(soluzione, ordinate);
  }
  let c = 0; for (let k = 0; k < m.dim; k++) c += t[k] * g[k];
  let lo = 0, hi = ordinate.length;
  while (lo < hi) { const x = (lo + hi) >> 1; if (ordinate[x] <= c + 1e-6) lo = x + 1; else hi = x; }
  return percentualeDaPosizione(Math.max(0, ordinate.length - lo - 1), ordinate.length);
}

/** Percentuale 0..99.9 (null se una delle due parole non è nel motore della lingua). */
export async function percentualeLingua(env, lingua, soluzione, tentativo) {
  if (!LINGUE_MOTORE.includes(lingua)) return null;
  try { return percentualeModello(await carica(env, lingua), soluzione, tentativo); } catch { return null; }
}

/** /api/motore/<xx>/vocabolario.txt|vettori.bin: i file del motore per l'app (si scaricano una volta). */
export async function fileMotore(env, percorso) {
  const m = /^\/api\/motore\/([a-z]{2})\/(vocabolario\.txt|vettori\.bin)$/.exec(percorso);
  if (!m || !LINGUE_MOTORE.includes(m[1])) return new Response('non trovato', { status: 404 });
  let r; try { r = await env.ASSETS.fetch(new Request('https://affinity.invalid/data/motore/' + m[1] + '/' + m[2])); } catch { return new Response(null, {status:503,headers:{'retry-after':'60'}}); }
  if (!r.ok) return new Response('non trovato', { status: 404 });
  return new Response(r.body, { headers: { 'content-type': m[2].endsWith('.txt') ? 'text/plain; charset=utf-8' : 'application/octet-stream', 'cache-control': 'public, max-age=86400' } });
}
