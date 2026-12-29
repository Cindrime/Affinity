// Proposte condivise esclusivamente per Solo. Non importare questo archivio nei calcoli competitivi.
import { LINGUE_MIRA, regolaAccesa, righeEnigmaMira, valoreMira } from './affinita_mira.js';
import { enigmi, inLingua, rispostaEsatta } from './percorsi.js';
import { copre } from './lingue_enigma.js';
import { elencoComposti, piana, CHIAVE_COMPOSTI } from './composti.js';

const versione = 'r9-ed-8079056ea689-hh8-v1';
const dizionari = new WeakMap();
async function ammessa(env, lingua, parola) {
  if (!dizionari.has(env.ASSETS)) dizionari.set(env.ASSETS, new Map());
  const m = dizionari.get(env.ASSETS);
  if (/[ '-]/.test(parola) && !await regolaAccesa(env, CHIAVE_COMPOSTI)) return false;
  if (!m.has(lingua)) {
    const base = lingua === 'it' ? '/apps/gioco/assets/dati/' : '/data/motore/' + lingua + '/';
    const r = await env.ASSETS.fetch(new Request('https://affinity.invalid' + base + 'vocabolario.txt'));
    if (!r.ok) return false;
    m.set(lingua, '\n' + (await r.text()).replaceAll('\r','') + '\n');
  }
  if (m.get(lingua).includes('\n' + parola + '\n')) return true;
  return await regolaAccesa(env, CHIAVE_COMPOSTI) && (await elencoComposti(env, lingua)).get(piana(parola)) === parola;
}

async function impronta(dati) {
  const h = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(JSON.stringify(dati)));
  return Array.from(new Uint8Array(h), x => x.toString(16).padStart(2,'0')).join('');
}
export async function cacheSolo({env,uid,st,ora}, b) {
  const no = status => Response.json({errore:'Cache Solo non disponibile'}, {status});
  if (!uid || env.R8_CACHE_INTERNA !== versione || !env.ASSETS) return no(404);
  const l = b?.locale === 'pt-BR' ? 'pt' : b?.locale;
  const w = b?.parola, v = b?.centesimi, e = enigmi.get(b?.enigma);
  if (b?.versione !== versione || !LINGUE_MIRA.includes(l) || !e || !copre(e,[l]) ||
      typeof w !== 'string' || w.length > 64 || w !== w.normalize('NFC').toLowerCase() ||
      !/^\p{L}+(?:[ '-]\p{L}+)*$/u.test(w) ||
      (v !== undefined && (!Number.isInteger(v) || v < 0 || v >= 10000))) return no(400);
  const x = inLingua(e,l);
  if (rispostaEsatta([x.parola,...(x.forme||[])],w,l)) return no(400);
  const bucket = 'r8:' + await impronta([uid,versione]);
  const minuto = Math.floor(ora/60000);
  const ok = await st.transaction(async tx => {
    const k = bucket + ':limite', z = await tx.get(k);
    const n = z?.minuto === minuto ? z.n : 0;
    if (n >= 60) return false;
    await tx.put(k,{minuto,n:n+1});
    return true;
  });
  if (!ok) return no(429);
  for (const k of ['affinita_r8','affinita_mira','affinita_stime','affinita_dal_server'])
    if (!await regolaAccesa(env,'funzioni.'+k)) return no(403);
  if (!await ammessa(env,l,w)) return no(400);
  const noto = valoreMira(await righeEnigmaMira(env,l,e.id),w);
  if (noto !== undefined) return Response.json({fonte:'tabella',centesimi:noto,versione});
  const key = 'r8:proposta:' + await impronta([versione,l,x.parola.normalize('NFC').toLowerCase(),w]);
  const cents = await st.transaction(async tx => {
    const hit = await tx.get(key);
    if (hit !== undefined || v === undefined) return hit ?? null;
    const n = await tx.get(bucket) ?? 0;
    if (n >= 4096) return null;
    await tx.put(key,v);
    await tx.put(bucket,n+1);
    return v;
  });
  return Response.json({versione,centesimi:cents,fonte:'proposta-solo'});
}
