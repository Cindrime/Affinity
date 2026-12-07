// Aiuti comuni dei test di QA (qa_*.test.mjs): giocatori veri sul Worker in memoria, niente server vero.
import { readFile } from 'node:fs/promises';
import { enigmi, inLingua, formeIn } from '../eco/percorsi.js';

export const LINGUE = ['it', 'en', 'es', 'pt', 'fr', 'de'];
export const api = (a, u, rotta, corpo) => a.chiama('/api/acc/' + rotta, { token: u.token, corpo });
// i file veri (motori caldo/freddo, catalogo, categorie) come li serve ASSETS
export function assets(a) {
  a.env.ASSETS = { fetch: async (r) => {
    try { return new Response(await readFile(new URL('..' + new URL(r.url).pathname, import.meta.url))); }
    catch { return new Response('no', { status: 404 }); }
  } };
}
export const accendi = (a) => a.U.ctx.storage.put('cfg:eco', { scritture: true });
export const saldo = async (a, u) => (await a.U.ctx.storage.get('eco:' + u.id))?.monete;
export const regali = async (a, u) => (await a.U.ctx.storage.get('r:' + u.id)) || [];
export const moneteRegali = async (a, u) => (await regali(a, u)).reduce((t, x) => t + (x.monete || 0), 0);
export async function movimenti(a, u) { return [...(await a.U.ctx.storage.list({ prefix: 'mv:' + u.id + ':' })).values()]; }
// la parola che vale per quella lingua
export const parolaIn = (id, lg) => inLingua(enigmi.get(id), lg).parola;
// una parola di un'altra lingua che NON è accettata nella lingua lg (se esiste)
export function parolaStraniera(id, lg) {
  const e = enigmi.get(id), mie = new Set(formeIn(e, lg).map((x) => x.normalize('NFD').replace(/[̀-ͯ]/g, '')));
  for (const l of LINGUE) { if (l === lg) continue; const p = inLingua(e, l).parola; if (!mie.has(p.normalize('NFD').replace(/[̀-ͯ]/g, ''))) return p; }
  return null;
}
// due giocatori di lingue diverse si trovano in coda (stessa partita)
export async function abbina(a, u1, l1, u2, l2, rotta = 'duello-cerca', enigma) {
  const st = a.U.ctx.storage;
  const r1 = await api(a, u1, rotta, { enigma, lingua: l1 });
  if (r1.status !== 200) throw new Error(rotta + ' ' + r1.status + ' ' + JSON.stringify(r1.j));
  const d = r1.j.duello;
  const x = await st.get('dl:' + d.codice); x.t -= 1000; await st.put('dl:' + d.codice, x);
  const d2 = (await api(a, u2, rotta, { enigma, lingua: l2 })).j.duello;
  if (d2.codice !== d.codice) throw new Error('non abbinati');
  return d2;
}
