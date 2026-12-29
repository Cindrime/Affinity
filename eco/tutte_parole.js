// Tutte le parole (29/12/2026, Andrei: «voglio tutte le parole del mondo nel server»).
// Oltre al vocabolario del telefono e ai composti, il server conosce le parole di data/parole/<lingua>/ (calcolate da
// strumenti/parole su testi con licenza libera e Wikidata). Per ognuna c'è la parola del gioco che le somiglia di più:
// il voto è il suo. Si legge solo il pezzo che serve. Per aggiungere parole non serve una build.
// Riga: chiave (senza accenti, spazi e segni) \t parola simile ('' = nessuna) \t grafia ('' = la chiave) \t '~' forse un refuso
// Interruttore «Tutte le parole» (funzioni.tutte_le_parole).
import { erroreRotta } from "./errore_rotta.js";
import { regolaAccesa } from "./affinita_mira.js";
import { LINGUE_COMPOSTI, piana, pulisciComposto } from "./composti.js";

export const CHIAVE_PAROLE = "funzioni.tutte_le_parole";
const MAX_PEZZI = 12;
const memoria = new WeakMap(); // ASSETS → Map(percorso → Promise), i pezzi usati di recente

function leggi(env, percorso, come) {
  if (!memoria.has(env.ASSETS)) memoria.set(env.ASSETS, new Map());
  const m = memoria.get(env.ASSETS);
  let p = m.get(percorso);
  if (p) { m.delete(percorso); m.set(percorso, p); return p; }
  p = (async () => {
    const r = await env.ASSETS.fetch(new Request("https://affinity.invalid/data/parole/" + percorso));
    if (r.status === 404) return null;
    if (!r.ok) throw Error("Parole non disponibili");
    const b = new Uint8Array(await r.arrayBuffer());
    const corpo = b[0] === 31 && b[1] === 139 ? new Response(new Response(b).body.pipeThrough(new DecompressionStream("gzip"))) : new Response(b);
    return corpo[come]();
  })().catch(() => { m.delete(percorso); return null; });
  m.set(percorso, p);
  if (m.size > MAX_PEZZI) m.delete(m.keys().next().value);
  return p;
}

export async function parteDi(chiave, parti) {
  const h = new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(chiave)));
  return (((h[0] << 24) | (h[1] << 16) | (h[2] << 8) | h[3]) >>> 0) % parti;
}

/** { voce, somiglia, sospetta } se il server conosce la parola e il telefono no; sennò null. */
export async function cercaParola(env, lingua, testo) {
  const k = piana(testo);
  if (!env?.ASSETS || !LINGUE_COMPOSTI.includes(lingua) || k.length < 3 || k.length > 40 || !/^\p{L}+$/u.test(k)) return null;
  if (!(await regolaAccesa(env, CHIAVE_PAROLE))) return null;
  const testa = await leggi(env, lingua + "/testa.json", "json");
  if (testa?.formato !== 1) return null;
  const righe = await leggi(env, `${lingua}/p${await parteDi(k, testa.parti)}.txt.gz`, "text");
  const i = righe?.indexOf("\n" + k + "\t") ?? -1;
  if (i < 0) return null;
  const [, somiglia = "", voce = "", segno = ""] = righe.slice(i + 1, righe.indexOf("\n", i + 1)).split("\t");
  // «gattonero» scritto con uno spazio qualsiasi non è una parola: lo spazio vale solo se la voce lo ha
  if (/[\s'-]/.test(pulisciComposto(testo)) && !/[\s'-]/.test(voce)) return null;
  return { voce: voce || k, somiglia, sospetta: segno === "~" };
}

/** GET /api/parola/<lingua>/<parola> */
export async function parolaHttp(req, env, percorso) {
  if (req.method !== "GET") return new Response(null, { status: 405, headers: { allow: "GET" } });
  const m = /^\/api\/parola\/([a-z]{2})\/([^/]{1,200})$/.exec(percorso);
  let t = null;
  try { t = m && decodeURIComponent(m[2]); } catch { /* indirizzo scritto male */ }
  if (!t || t.length > 64 || !LINGUE_COMPOSTI.includes(m[1])) return erroreRotta(404);
  const p = await cercaParola(env, m[1], t);
  return Response.json(p ? { nota: true, ...p } : { nota: false }, { headers: { "cache-control": "public, max-age=600" } });
}
