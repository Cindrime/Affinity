// Diario di Mira nelle 6 lingue del gioco (11/12/2026), solo lato server.
//
// La pagina della settimana nasce in italiano (diarioAutomatico in worker.js); poi il cron la traduce
// nelle altre 5 lingue con i modelli di testo aperti di Workers AI (eco/modelli_aperti.js) e salva le
// traduzioni dentro la pagina stessa (di:<settimana>.lingue.<xx>). Lo stesso giro traduce anche le pagine
// già scritte prima (migrazione una tantum, qualche pagina per giro).
//
// Le build già uscite chiamano GET /api/diario senza dire la lingua. Il server la deduce così:
//   1. ?lingua=xx (build future);
//   2. l'ultima lingua di gioco vista dallo stesso indirizzo (eventi delle partite, chiamate dell'account,
//      motori delle lingue scaricati): si salva solo un'impronta dell'indirizzo, mai l'indirizzo, e si
//      cancella dopo 30 giorni;
//   3. Accept-Language (versione web);
//   4. il paese della connessione (Cloudflare);
//   5. italiano.
// Se la traduzione della pagina in quella lingua non c'è ancora, si vede l'italiano come prima.

import { MODELLI_TESTO_APERTI, testoRisposta } from "./modelli_aperti.js";
import { LINGUE_GIOCO } from "./percorsi.js";
import { conNomeMira } from "./nome_guida.js";

export const LINGUE_DIARIO = LINGUE_GIOCO; // it, en, es, pt (brasiliano), fr, de
const ALTRE = LINGUE_DIARIO.filter((l) => l !== "it");
const NOMI = { en: "inglese", es: "spagnolo", pt: "portoghese del Brasile", fr: "francese", de: "tedesco" };
const PAESI = {
  it: ["IT", "SM", "VA"],
  es: ["ES", "MX", "AR", "CO", "CL", "PE", "VE", "EC", "GT", "CU", "BO", "DO", "HN", "PY", "SV", "NI", "CR", "PA", "UY", "PR", "GQ"],
  pt: ["BR", "PT", "AO", "MZ", "CV", "GW", "ST", "TL"],
  fr: ["FR", "BE", "LU", "MC", "SN", "CI", "CM", "ML", "BF", "NE", "TG", "BJ", "GA", "CG", "CD", "MG", "HT", "DZ", "MA", "TN"],
  de: ["DE", "AT", "LI"],
};
const GIORNI_IMPRONTA = 30;
const MAX_TENTATIVI = 5;

export const linguaDiario = (x) => {
  const l = String(x || "").trim().toLowerCase().slice(0, 2);
  return LINGUE_DIARIO.includes(l) ? l : null;
};

/** Prima lingua del gioco in un'intestazione Accept-Language («pt-BR,pt;q=0.9,en;q=0.8» → pt). */
export function linguaDaAccept(h) {
  if (!h) return null;
  const voci = String(h).split(",").map((v, i) => {
    const [tag, ...par] = v.trim().split(";");
    const q = par.map((p) => p.trim()).find((p) => p.startsWith("q="));
    return { l: linguaDiario(tag), q: q ? +q.slice(2) || 0 : 1, i };
  }).filter((v) => v.l && v.q > 0 && !/^\*/.test(v.l));
  voci.sort((a, b) => b.q - a.q || a.i - b.i);
  return voci.length ? voci[0].l : null;
}

/** Lingua probabile dal paese della connessione; fuori dai paesi delle 6 lingue, inglese. */
export function linguaDaPaese(cc) {
  const p = String(cc || "").toUpperCase();
  if (!/^[A-Z]{2}$/.test(p) || p === "XX" || p === "T1") return null;
  for (const [l, paesi] of Object.entries(PAESI)) if (paesi.includes(p)) return l;
  return "en";
}

/** Impronta dell'indirizzo (SHA-256 con il segreto del server): l'indirizzo vero non si salva mai. */
export async function improntaIndirizzo(ip, segreto) {
  if (!ip) return "";
  const b = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(String(segreto || "") + "|diario|" + ip));
  return [...new Uint8Array(b)].slice(0, 12).map((x) => x.toString(16).padStart(2, "0")).join("");
}

/** La lingua di gioco che una richiesta dell'app rivela, senza consumare la richiesta originale. */
export async function linguaDellaRichiesta(req, percorso) {
  const motore = /^\/api\/motore\/([a-z]{2})\//.exec(percorso);
  if (motore && req.method === "GET") return linguaDiario(motore[1]);
  if (req.method !== "POST") return null;
  if (percorso !== "/api/fb/eventi" && !percorso.startsWith("/api/acc/")) return null;
  if (+(req.headers.get("content-length") || 0) > 400000) return null;
  let b; try { b = await req.clone().json(); } catch (e) { return null; }
  if (Array.isArray(b)) {
    // eventi del gioco: conta l'ultima partita giocata (gli enigmi seguono la lingua dell'app)
    for (let i = b.length - 1; i >= 0; i--) {
      const x = b[i];
      if (x && typeof x === "object" && x.tipo === "partita" && linguaDiario(x.lingua) === x.lingua) return x.lingua;
    }
    return null;
  }
  return b && typeof b === "object" && linguaDiario(b.lingua) === b.lingua ? b.lingua : null;
}

// Nell'istanza del Worker: evita di riscrivere la stessa lingua per lo stesso indirizzo a ogni richiesta.
const giaViste = new Map();
/** Ricorda (in sottofondo) la lingua vista da questo indirizzo; una scrittura solo quando cambia o ogni 6 ore. */
export async function ricordaLingua(env, req, percorso, segreto) {
  const l = await linguaDellaRichiesta(req, percorso);
  if (!l) return false;
  const chiave = await improntaIndirizzo(req.headers.get("cf-connecting-ip"), segreto);
  if (!chiave) return false;
  const prima = giaViste.get(chiave);
  if (prima && prima.l === l && Date.now() - prima.t < 6 * 3600000) return false;
  if (giaViste.size > 5000) giaViste.clear();
  giaViste.set(chiave, { l, t: Date.now() });
  await env.RACCOLTA.get(env.RACCOLTA.idFromName("principale")).fetch(new Request("https://x/api/diario-lingua-ip", {
    method: "POST", headers: { "x-admin": segreto, "content-type": "application/json" }, body: JSON.stringify({ chiave, lingua: l }),
  }));
  return true;
}

/** Intestazioni interne per GET /api/diario: le mette solo il Worker d'ingresso (quelle del telefono non passano). */
export async function intestazioniDiario(req, segreto) {
  const u = new URL(req.url);
  return {
    "x-diario-lingua": linguaDiario(u.searchParams.get("lingua")) || "",
    "x-diario-ip": await improntaIndirizzo(req.headers.get("cf-connecting-ip"), segreto),
    "x-diario-accept": linguaDaAccept(req.headers.get("accept-language")) || "",
    "x-diario-paese": linguaDaPaese((req.cf && req.cf.country) || req.headers.get("cf-ipcountry")) || "",
  };
}

/** Nel Durable Object: la lingua in cui mostrare il diario a questa richiesta. */
export async function scegliLingua(st, req) {
  const h = (n) => req.headers.get(n) || "";
  const esplicita = linguaDiario(h("x-diario-lingua"));
  if (esplicita) return { lingua: esplicita, da: "parametro" };
  const ip = h("x-diario-ip");
  if (/^[0-9a-f]{24}$/.test(ip)) {
    const v = await st.get("ipl:" + ip);
    if (v && linguaDiario(v.l) && Date.now() - (v.t || 0) < GIORNI_IMPRONTA * 86400000) return { lingua: v.l, da: "gioco" };
  }
  const acc = linguaDiario(h("x-diario-accept"));
  if (acc) return { lingua: acc, da: "browser" };
  const paese = linguaDiario(h("x-diario-paese"));
  if (paese) return { lingua: paese, da: "paese" };
  return { lingua: "it", da: "predefinita" };
}

export async function salvaLinguaIp(st, chiave, lingua) {
  if (!/^[0-9a-f]{24}$/.test(String(chiave)) || !linguaDiario(lingua)) return false;
  await st.put("ipl:" + chiave, { l: lingua, t: Date.now() });
  return true;
}

/** La pagina come la vede il giocatore: stessa forma di prima (titolo, testo, quando, settimana) nella sua lingua. */
export function paginaInLingua(p, lingua) {
  const { lingue, tentativiLingue, ...base } = p || {};
  const t = lingua !== "it" && lingue && lingue[lingua];
  if (t && t.testo) return { ...base, titolo: conNomeMira(t.titolo || base.titolo), testo: conNomeMira(t.testo), lingua };
  return { ...base, ...(base.titolo != null ? { titolo: conNomeMira(base.titolo) } : {}), ...(base.testo != null ? { testo: conNomeMira(base.testo) } : {}), lingua: "it" };
}

function prompt(p, lingua) {
  return "Traduci in " + NOMI[lingua] + " questa pagina del diario pubblico di Mira, l'intelligenza del gioco di parole AFFINITY. "
    + "Mantieni la prima persona, il tono caldo e un po' misterioso e la lunghezza. Non aggiungere né togliere fatti. "
    + "I nomi Mira e AFFINITY restano uguali. Le parole del gioco tra virgolette «» traducile nella parola corrispondente "
    + "della lingua di arrivo, tra le virgolette tipiche di quella lingua. "
    + (lingua === "pt" ? "Usa il portoghese del Brasile (pt-BR), non quello europeo. " : "")
    + "Rispondi SOLO con un oggetto JSON {\"titolo\": \"...\", \"testo\": \"...\"}.\n\n"
    + JSON.stringify({ titolo: p.titolo || "", testo: p.testo || "" });
}

function leggiTraduzione(r, originale) {
  const t = testoRisposta(r), i = t.indexOf("{"), k = t.lastIndexOf("}");
  if (i < 0 || k <= i) return null;
  let j; try { j = JSON.parse(t.slice(i, k + 1)); } catch (e) { return null; }
  const testo = String((j && j.testo) || "").replace(/[<>\u0000-\u0009\u000b-\u001f]/g, "").trim().slice(0, 2400);
  const titolo = String((j && j.titolo) || "").replace(/[<>\u0000-\u001f]/g, "").trim().slice(0, 90);
  const n = String(originale.testo || "").length;
  // una traduzione vera ha più o meno la stessa lunghezza; e non deve essere rimasta in italiano
  if (testo.length < Math.max(40, n * 0.5) || testo.length > n * 2 + 200) return null;
  if (testo === String(originale.testo || "").trim()) return null;
  return { titolo, testo };
}

/**
 * Traduce le pagine del diario a cui manca qualche lingua (le più recenti per prime), al massimo `max`
 * traduzioni per giro. Se il modello non risponde bene si riprova ai giri dopo, fino a 5 volte per lingua.
 */
export async function traduciDiario(st, ai, { max = 10, modelli = MODELLI_TESTO_APERTI } = {}) {
  if (!ai || typeof ai.run !== "function") return { tradotte: 0, motivo: "nessun modello" };
  const pagine = await st.list({ prefix: "di:", reverse: true, limit: 30 });
  let tradotte = 0, fallite = 0, chiamate = 0;
  for (const [k, p] of pagine) {
    if (!p || !p.testo) continue;
    for (const l of ALTRE) {
      if (chiamate >= max) return { tradotte, fallite, finito: false };
      if (p.lingue && p.lingue[l] && p.lingue[l].testo) continue;
      if (((p.tentativiLingue || {})[l] || 0) >= MAX_TENTATIVI) continue;
      chiamate++;
      let fatta = null;
      for (const modello of modelli) {
        try {
          const r = await ai.run(modello, { messages: [{ role: "user", content: prompt(p, l) }], max_tokens: 900, temperature: 0.3 });
          fatta = leggiTraduzione(r, p);
          if (fatta) break;
        } catch (e) { console.log("DIARIO_LINGUE", l, modello, String(e)); }
      }
      // rilegge la pagina: nel frattempo può essere stata riscritta a mano (POST /api/diario)
      const ora = await st.get(k);
      if (!ora || ora.testo !== p.testo) continue;
      if (fatta) {
        ora.lingue = { ...(ora.lingue || {}), [l]: { ...fatta, quando: new Date().toISOString() } };
        tradotte++;
      } else {
        ora.tentativiLingue = { ...(ora.tentativiLingue || {}), [l]: ((ora.tentativiLingue || {})[l] || 0) + 1 };
        fallite++;
      }
      await st.put(k, ora);
      Object.assign(p, ora);
    }
  }
  return { tradotte, fallite, finito: true };
}

/** Toglie le impronte degli indirizzi più vecchie di 30 giorni (poche alla volta, a ogni giro del cron). */
export async function pulisciImpronte(st, limite = 500) {
  // si scorre tutto l'elenco a pezzi, ripartendo da dove si era arrivati al giro prima
  const da = (await st.get("iplCursore")) || "ipl:";
  const voci = [...(await st.list({ prefix: "ipl:", start: da, limit: limite }))];
  const vecchie = voci.filter(([, v]) => !v || Date.now() - (v.t || 0) > GIORNI_IMPRONTA * 86400000).map(([k]) => k);
  if (vecchie.length) await st.delete(vecchie);
  await st.put("iplCursore", voci.length < limite ? "ipl:" : voci[voci.length - 1][0] + "\u0000");
  return vecchie.length;
}

/** Quante pagine hanno già tutte le lingue (per il controllo dal pannello o da un workflow). */
export async function statoLingue(st) {
  const out = [];
  for (const [, p] of await st.list({ prefix: "di:", reverse: true, limit: 30 })) {
    if (!p) continue;
    out.push({ settimana: p.settimana, lingue: ["it", ...ALTRE.filter((l) => p.lingue && p.lingue[l] && p.lingue[l].testo)], tentativi: p.tentativiLingue || {} });
  }
  return { pagine: out, complete: out.filter((x) => x.lingue.length === LINGUE_DIARIO.length).length, totale: out.length };
}
