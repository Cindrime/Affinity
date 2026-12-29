// Parole composte scritte con lo spazio (29/12/2026, Andrei: «permettere gli spazi, in futuro molte più parole composte»).
// L'elenco sta in data/composti/<lingua>.json (strumenti/composti/prepara.mjs) e vale per app e server: tutto ciò che scrive
// il giocatore («libero professionista», «liberoprofessionista», «libero-professionista») porta alla stessa voce.
// Voto di un composto, uguale nell'app (Sasd.valuta): il suo voto nelle tabelle dell'enigma, sennò quello della parola
// equivalente («nuove» di Mira), sennò il più alto fra i suoi pezzi di almeno 3 lettere.
// Interruttore «Parole composte» (funzioni.parole_composte): spento = si riconoscono solo le soluzioni composte.
import { erroreRotta } from "./errore_rotta.js";
import { senzaParticella, verboConParticella } from "./particelle.js";
import { cercaParola } from "./tutte_parole.js";
import { punteggiMira, regolaAccesa, righeEnigmaMira, valoreMira } from "./affinita_mira.js";

export const CHIAVE_COMPOSTI = "funzioni.parole_composte";
export const LINGUE_COMPOSTI = ["it", "en", "es", "pt", "fr", "de"];
/** Un pezzo del composto è la soluzione stessa («luna di miele» per «luna»): molto vicino, mai 100. */
export const PEZZO_SOLUZIONE = 80;

export const pulisciComposto = (t) => String(t ?? "").normalize("NFC").toLowerCase().replace(/[’`]/g, "'").replace(/[‐‑‒–—−]/g, "-")
  .replace(/\s*-\s*/g, "-").replace(/\s+/g, " ").trim();
/** Senza accenti, spazi, trattini e apostrofi (come Sasd._piana nell'app). */
export const piana = (t) => pulisciComposto(t).replace(/œ/g, "oe").replace(/æ/g, "ae").replace(/ß/g, "ss")
  .normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[\s'-]/g, "");
export const pezziDi = (voce) => pulisciComposto(voce).split(/[\s'-]+/).filter((p) => p.length >= 3);

const elenchi = new WeakMap(); // ASSETS → Map(lingua → Promise<Map(piana → voce)>)
export function elencoComposti(env, lingua) {
  if (!LINGUE_COMPOSTI.includes(lingua) || !env?.ASSETS) return Promise.resolve(new Map());
  if (!elenchi.has(env.ASSETS)) elenchi.set(env.ASSETS, new Map());
  const m = elenchi.get(env.ASSETS);
  if (!m.has(lingua)) m.set(lingua, (async () => {
    const r = await env.ASSETS.fetch(new Request("https://affinity.invalid/data/composti/" + lingua + ".json"));
    if (!r.ok) throw Error("Elenco dei composti non disponibile");
    const j = await r.json();
    if (j?.formato !== 1 || j.lingua !== lingua || !Array.isArray(j.voci)) throw Error("Elenco dei composti non valido");
    return new Map(j.voci.map((v) => [piana(v), v]));
  })().catch(() => { m.delete(lingua); return new Map(); })); // si riprova alla prossima parola
  return m.get(lingua);
}

/** Come si chiama nel gioco ciò che ha scritto il giocatore: { parola } da valutare com'è, oppure { parola, pezzi }. */
async function risolvi(env, lingua, id, testo) {
  const v = pulisciComposto(testo), conSegni = /[\s'-]/.test(v);
  const mira = id ? await punteggiMira(env, lingua) : null;
  const righe = mira ? await righeEnigmaMira(env, lingua, id) : null;
  if (valoreMira(righe, v) !== undefined || (!conSegni && mira?.nuove?.[v])) return { parola: v };
  const voce = (await elencoComposti(env, lingua)).get(piana(v));
  if (!voce && !conSegni) return { parola: v };
  const forme = [...new Set([v, voce].filter(Boolean).flatMap((x) => [x, x.replace(/-/g, " "), x.replace(/[\s-]/g, ""), x.replace(/[\s'-]/g, ""), x.replace(/ /g, "-")]))];
  const giudicata = forme.find((x) => valoreMira(righe, x) !== undefined) ?? forme.find((x) => mira?.nuove?.[x]);
  if (giudicata) return { parola: giudicata };
  if (voce) return { parola: voce, pezzi: pezziDi(voce) };
  return { parola: v.replace(/[\s'-]/g, ""), ignota: true }; // «porta foglio» = «portafoglio»; se non esiste resta sconosciuta
}

/**
 * Percentuale di ciò che ha scritto il giocatore, composti compresi. [valuta](parola) è il calcolo di sempre per una
 * parola sola; [esatta](parola) dice se è la soluzione. null = parola sconosciuta.
 */
export async function percentualeTesto(env, lingua, id, testo, valuta, esatta = () => false) {
  const x = await percentualeNota(env, lingua, id, testo, valuta, esatta);
  if (x != null) return x;
  // una delle parole che il gioco non ha e che il server conosce (eco/parole.js): vale come la parola più simile
  const p = await cercaParola(env, lingua, testo);
  if (!p) return x;
  const suo = id ? valoreMira(await righeEnigmaMira(env, lingua, id), p.voce) : undefined;
  if (suo !== undefined) return valuta(p.voce);
  if (!p.somiglia) return 0;
  return esatta(p.somiglia) ? PEZZO_SOLUZIONE : valuta(p.somiglia);
}
async function percentualeNota(env, lingua, id, testo, valuta, esatta) {
  const v = String(testo).normalize("NFC").trim().toLowerCase();
  if (!(await regolaAccesa(env, CHIAVE_COMPOSTI))) return valuta(v);
  const r = await risolvi(env, lingua, id, v);
  // «to whisper»: la frase intera non c'è, vale la parola senza la particella
  const solo = r.ignota ? senzaParticella(pulisciComposto(v), lingua) : v;
  if (r.ignota && solo !== pulisciComposto(v)) {
    const x = esatta(solo) ? PEZZO_SOLUZIONE : await percentualeTesto(env, lingua, id, solo, valuta, esatta);
    if (x != null) return x;
  }
  if (!r.pezzi) {
    const x = await valuta(r.parola), verbo = x == null && r.ignota ? verboConParticella(pulisciComposto(v), lingua) : null;
    return !verbo ? x : esatta(verbo) ? PEZZO_SOLUZIONE : valuta(verbo);
  }
  let migliore = null;
  for (const p of r.pezzi) {
    const x = esatta(p) ? PEZZO_SOLUZIONE : await valuta(p);
    if (x != null && (migliore == null || x > migliore)) migliore = x;
  }
  return migliore ?? 0; // composto conosciuto, nessun legame
}

/** La parola è una voce dell'elenco (con l'interruttore acceso)? */
export async function compostoNoto(env, lingua, testo) {
  if (await cercaParola(env, lingua, testo)) return true;
  if (!(await regolaAccesa(env, CHIAVE_COMPOSTI))) return false;
  // con l'articolo o la particella basta la parola sola: chi chiama sa già che ha un voto
  const v = pulisciComposto(testo), solo = senzaParticella(v, lingua);
  const elenco = await elencoComposti(env, lingua);
  return elenco.has(piana(v)) || !!verboConParticella(solo, lingua) || (solo !== v && (/^\p{L}+$/u.test(solo) || elenco.has(piana(solo))));
}

/** GET /api/composti/<lingua>?v=<versione che l'app ha già> → l'elenco, oppure 204 se è lo stesso. */
export async function compostiHttp(req, env, url) {
  if (req.method !== "GET") return new Response(null, { status: 405, headers: { allow: "GET" } });
  const l = /^\/api\/composti\/([a-z]{2})$/.exec(url.pathname)?.[1];
  if (!LINGUE_COMPOSTI.includes(l)) return erroreRotta(404);
  const r = await env.ASSETS.fetch(new Request("https://affinity.invalid/data/composti/" + l + ".json"));
  if (!r.ok) return erroreRotta(503, { "retry-after": "60" });
  const testo = await r.text(), v = /"versione":"([0-9a-f]+)"/.exec(testo.slice(0, 200))?.[1];
  const intestazioni = { "cache-control": "public, max-age=300" };
  if (v && url.searchParams.get("v") === v) return new Response(null, { status: 204, headers: intestazioni });
  return new Response(testo, { headers: { ...intestazioni, "content-type": "application/json; charset=utf-8" } });
}
