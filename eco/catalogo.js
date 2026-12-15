// Catalogo Studio (6/12/2026): dal pannello admin si creano premi (emblemi, medaglie, trofei, coppe,
// traguardi), skin dei personaggi e bundle del negozio, con immagini di Mira (FLUX sul pod), senza
// una nuova build. Vive nello stesso archivio di «Modifica aspetto» (Durable Object Aspetto): il
// manifesto ha due gruppi in più, «premi» e «bundle», e le immagini usano gli stessi file «img:».
//
// Ogni voce nasce come bozza (la vede solo l'admin), poi si pubblica. Un premio ritirato non si può
// più vincere né comprare, ma chi l'ha già vinto se lo tiene: per questo resta nel manifesto.
// I titoli non entrano mai nel catalogo: si meritano giocando (scelta di Andrei).

import { SPESA_MAX } from "./config.js";

export const LINGUE = ["it", "en", "es", "pt", "fr", "de"];
const NOMI_LINGUE = { it: "italiano", en: "inglese", es: "spagnolo", pt: "portoghese (Brasile)", fr: "francese", de: "tedesco" };

/** Tipi di premio → scheda della bacheca dove compare. */
export const TIPI_PREMIO = { emblema: "badge", medaglia: "medaglie", trofeo: "trofei", coppa: "trofei", traguardo: "trofei", skin: "skin",
  // fase 2 (7/12/2026): contenuti creati con l'IA per il negozio, si comprano con le monete del gioco
  sfondo: "sfondi", ritratto: "ritratti" };
export const RARITA = ["Comune", "Non comune", "Rara", "Epica", "Leggendaria", "Mitica", "Infinity"];
/** Regole di sblocco: le stesse misure che il gioco sa contare (servizi/premi.dart). */
export const MISURE = new Set([
  "risolti", "serie", "perfetti", "pochiIndizi", "partite", "grado", "stagioni", "livello", // come oggi
  "tema", "accessi", "stelleAvventura", "partiteEvento", "vittorieEvento", // nuove (6/12/2026)
  "manuale", // lo dà l'admin (regalo) o il server (tornei, leghe)
]);
export const PERSONAGGI = ["aehtra", "atlas", "echo", "loki", "nova", "nyx"];
export const POSE = ["base", "parla", "posa2"];
/** Cosa può stare in un bundle (mai i titoli). */
// Solo a monete del gioco (scelta di Andrei, 6/12/2026): niente monete dentro, niente soldi veri.
const CONTENUTO_BUNDLE = new Set(["oggetto", "gettoni", "scudi"]);
const IMPRONTA = /^[0-9a-f]{24}$/;
const ID = /^[a-z0-9_]{3,48}$/;

const testo = (x, max) => String(x ?? "").replace(/\s+/g, " ").trim().slice(0, max);
const data = (x) => (typeof x === "string" && x && !isNaN(Date.parse(x)) ? new Date(x).toISOString() : undefined);
const intero = (x, min, max) => (Number.isFinite(+x) && Math.round(+x) >= min && Math.round(+x) <= max ? Math.round(+x) : null);

/** Testi nelle 6 lingue: l'italiano è obbligatorio, le altre facoltative. */
function lingue(x, max) {
  const o = {};
  if (typeof x === "string") x = { it: x };
  if (!x || typeof x !== "object") return o;
  for (const l of LINGUE) {
    const t = testo(x[l], max);
    if (t) o[l] = t;
  }
  return o;
}

function slug(s) {
  return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "")
    .replace(/[^a-z0-9]+/g, "_").replace(/^_|_$/g, "").slice(0, 24) || "voce";
}

export function nuovoId(prefisso, nome) {
  const r = Array.from(crypto.getRandomValues(new Uint8Array(3)), (b) => b.toString(16).padStart(2, "0")).join("");
  return `${prefisso}_${slug(nome)}_${r}`;
}

/** Controlla e ripulisce un premio mandato dal pannello. Restituisce [voce, errore]. */
export function pulisciPremio(b, vecchia) {
  const tipo = String(b.tipo || "");
  if (!TIPI_PREMIO[tipo]) return [null, "Tipo di premio non valido."];
  const nome = lingue(b.nome, 40), come = lingue(b.come, 120);
  if (!nome.it) return [null, "Serve il nome in italiano."];
  const rarita = RARITA.includes(b.rarita) ? b.rarita : "Rara";
  const r = b.regola || {};
  const misura = MISURE.has(r.misura) ? r.misura : "manuale";
  const regola = { misura };
  if (misura !== "manuale") {
    regola.soglia = intero(r.soglia, 1, 100000);
    if (regola.soglia == null) return [null, "La soglia della regola deve essere un numero da 1 a 100000."];
    if (misura === "tema") {
      regola.tema = testo(r.tema, 40);
      if (!regola.tema) return [null, "Scegli il tema per la regola «enigmi di un tema»."];
    }
  }
  const dal = data(b.dal), al = data(b.al);
  if (dal && al && Date.parse(al) <= Date.parse(dal)) return [null, "La data di fine deve venire dopo quella di inizio."];
  if ((misura === "partiteEvento" || misura === "vittorieEvento") && !(dal && al)) return [null, "Per le regole «durante l'evento» servono le date di inizio e fine."];
  const prezzo = b.prezzo == null || b.prezzo === "" ? null : intero(b.prezzo, 1, SPESA_MAX);
  // oltre SPESA_MAX il server rifiuterebbe la spesa e il premio resterebbe gratis sul telefono
  if (b.prezzo != null && b.prezzo !== "" && prezzo == null) return [null, `Il prezzo deve essere un numero di monete da 1 a ${SPESA_MAX}.`];
  const v = {
    id: vecchia?.id, tipo, nome, come, rarita, regola, prezzo,
    stato: vecchia?.stato || "bozza", prompt: testo(b.prompt, 800),
  };
  if (dal) v.dal = dal;
  if (al) v.al = al;
  if (tipo === "skin") {
    if (!PERSONAGGI.includes(b.personaggio)) return [null, "Scegli il personaggio della skin."];
    v.personaggio = b.personaggio;
    const pose = {};
    for (const p of POSE) if (IMPRONTA.test(String(b.pose?.[p] || ""))) pose[p] = b.pose[p];
    if (!pose.base) return [null, "Serve almeno la posa principale della skin."];
    v.pose = pose;
    // «evento»: nel periodo dal/al la vedono tutti al posto del personaggio normale
    v.evento = b.evento === true;
    if (v.evento && !(dal && al)) return [null, "Una skin per un evento ha bisogno delle date di inizio e fine."];
  } else {
    if (!IMPRONTA.test(String(b.img || ""))) return [null, "Serve l'immagine del premio."];
    v.img = b.img;
    // sfondo animato: video LTX (la licenza chiede di dire che è generato da una macchina: lo fa l'app)
    if (tipo === "sfondo" && b.video != null && b.video !== "") {
      if (!IMPRONTA.test(String(b.video))) return [null, "Video dello sfondo non valido."];
      v.video = b.video;
    }
  }
  return [v, null];
}

/** Controlla e ripulisce un bundle del negozio. */
export function pulisciBundle(b, vecchia, idValidi) {
  const nome = lingue(b.nome, 40), descrizione = lingue(b.descrizione, 160);
  if (!nome.it) return [null, "Serve il nome del bundle in italiano."];
  if (!IMPRONTA.test(String(b.img || ""))) return [null, "Serve l'immagine del bundle."];
  const contenuto = [];
  for (const c of Array.isArray(b.contenuto) ? b.contenuto.slice(0, 12) : []) {
    if (!CONTENUTO_BUNDLE.has(c?.tipo)) continue;
    if (c.tipo === "oggetto") {
      const id = String(c.id || "");
      if (/^(titolo|t\d+$)|^(cacciatore|brillante|poeta|cosmico|stratega|connessioni|oracolo|leggenda|stagione_)/.test(id)) return [null, "I titoli non si possono mettere nei bundle: si meritano giocando."];
      if (!/^[a-z0-9_]{2,60}$/.test(id) || (idValidi && !idValidi(id))) return [null, `Oggetto «${id}» non valido.`];
      contenuto.push({ tipo: "oggetto", id });
    } else {
      const n = intero(c.n, 1, 100000);
      if (n == null) return [null, "Quantità non valida nel bundle."];
      contenuto.push({ tipo: c.tipo, n });
    }
  }
  if (!contenuto.length) return [null, "Il bundle è vuoto: aggiungi almeno una cosa."];
  const prezzo = intero(b.prezzo, 1, SPESA_MAX);
  if (prezzo == null) return [null, `Serve il prezzo in monete, da 1 a ${SPESA_MAX}.`];
  const dal = data(b.dal), al = data(b.al);
  if (dal && al && Date.parse(al) <= Date.parse(dal)) return [null, "La data di fine deve venire dopo quella di inizio."];
  const v = {
    id: vecchia?.id, nome, descrizione, img: b.img, contenuto,
    prezzo,
    valore: intero(b.valore, 0, 10000000), // prezzo «pieno», per mostrare lo sconto
    limite: b.limite === 1 || b.limite === "1" ? 1 : null,
    stato: vecchia?.stato || "bozza", prompt: testo(b.prompt, 800),
  };
  if (dal) v.dal = dal;
  if (al) v.al = al;
  return [v, null];
}

/** Impronte di tutte le immagini usate dal catalogo (per non cancellarle). */
export function immaginiCatalogo(m) {
  const s = new Set();
  for (const p of Object.values(m.premi || {})) {
    if (p.img) s.add(p.img);
    if (p.video) s.add(p.video);
    for (const v of Object.values(p.pose || {})) s.add(v);
  }
  for (const b of Object.values(m.bundle || {})) if (b.img) s.add(b.img);
  return s;
}

const pubblica = (x) => { const { prompt, chi, ...resto } = x; return resto; };

/** Quello che vedono i giocatori: premi pubblicati e ritirati (chi li ha vinti li tiene), bundle in vendita. */
export function catalogoPubblico(m, ora = Date.now()) {
  const premi = {}, bundle = {};
  for (const [id, p] of Object.entries(m.premi || {})) if (p.stato === "pubblicato" || p.stato === "ritirato") premi[id] = pubblica(p);
  for (const [id, b] of Object.entries(m.bundle || {})) {
    if (b.stato !== "pubblicato") continue;
    if ((b.dal && Date.parse(b.dal) > ora) || (b.al && Date.parse(b.al) <= ora)) continue;
    bundle[id] = pubblica(b);
  }
  return { premi, bundle };
}

/** Le operazioni sul catalogo dentro il Durable Object. Modifica m; restituisce [azione, errore]. */
export function operaCatalogo(m, percorso, b, ora) {
  m.premi ||= {};
  m.bundle ||= {};
  const cosa = percorso.includes("bundle") ? "bundle" : "premio";
  const gruppo = cosa === "bundle" ? m.bundle : m.premi;
  // «/catalogo-stato-bundle» e «/catalogo-elimina-bundle» fanno lo stesso sui bundle
  if (percorso === "/catalogo-stato-bundle" || percorso === "/catalogo-elimina-bundle") percorso = percorso.slice(0, -7);
  if (percorso === "/catalogo-salva-premio" || percorso === "/catalogo-salva-bundle") {
    const vecchia = b.id ? gruppo[b.id] : null;
    if (b.id && !vecchia) return [null, "Voce non trovata."];
    const [v, e] = cosa === "bundle" ? pulisciBundle(b.voce || {}, vecchia) : pulisciPremio(b.voce || {}, vecchia);
    if (e) return [null, e];
    v.id = vecchia?.id || (ID.test(String(b.nuovoId || "")) ? b.nuovoId : nuovoId(cosa === "bundle" ? "bundle" : "x", v.nome.it));
    v.creato = vecchia?.creato || ora;
    v.modificato = ora;
    v.chi = b.chi;
    // un premio già pubblicato che cambia regola o immagine resta pubblicato: lo decide l'admin
    gruppo[v.id] = v;
    return [`${cosa} «${v.nome.it}» ${vecchia ? "modificato" : "creato come bozza"}`, null, v.id];
  }
  if (percorso === "/catalogo-stato") {
    const v = gruppo[b.id];
    if (!v) return [null, "Voce non trovata."];
    const nuovo = String(b.stato || "");
    if (!["bozza", "pubblicato", "ritirato"].includes(nuovo)) return [null, "Stato non valido."];
    if (nuovo === "bozza" && v.stato !== "bozza" && cosa === "premio") return [null, "Un premio già pubblicato non torna bozza: puoi ritirarlo."];
    v.stato = nuovo;
    v.modificato = ora;
    if (nuovo === "pubblicato") v.pubblicato ||= ora;
    return [`${cosa} «${v.nome.it}» → ${nuovo}`, null, v.id];
  }
  if (percorso === "/catalogo-elimina") {
    const v = gruppo[b.id];
    if (!v) return [null, "Voce non trovata."];
    if (cosa === "premio" && v.stato !== "bozza") return [null, "Si possono eliminare solo le bozze: un premio pubblicato si ritira."];
    delete gruppo[b.id];
    return [`${cosa} «${v.nome.it}» eliminato`, null, b.id];
  }
  return [null, "non trovato"];
}

/** Traduce nome e descrizione nelle altre 5 lingue con Workers AI (l'admin può correggere). */
export async function traduci(chiediAI, campi, { max = 200 } = {}) {
  const voci = Object.fromEntries(Object.entries(campi).filter(([, v]) => typeof v === "string" && v.trim()).map(([k, v]) => [k, v.trim().slice(0, max)]));
  if (!Object.keys(voci).length) return null;
  const altre = LINGUE.filter((l) => l !== "it");
  const t = await chiediAI(
    "Traduci questi testi di un gioco di parole per iPhone (nomi di premi e oggetti, avvisi e pagine del gioco; stile elegante e cosmico) " +
    "dall'italiano in: " + altre.map((l) => `${l} (${NOMI_LINGUE[l]})`).join(", ") + ". " +
    "I nomi propri dei personaggi (Surrexi, Atlas, Echo, Loki, Nova, Nyx) e la parola Allusive restano uguali. " +
    "Tieni la stessa lunghezza circa. Rispondi solo con JSON nella forma " +
    '{"campo": {"en": "...", "es": "...", "pt": "...", "fr": "...", "de": "..."}}.\n' +
    JSON.stringify(voci), max > 200 ? 2400 : 900);
  if (!t) return null;
  const a = t.indexOf("{"), z = t.lastIndexOf("}");
  let j;
  try { j = JSON.parse(t.slice(a, z + 1)); } catch (e) { return null; }
  const out = {};
  for (const k of Object.keys(voci)) {
    out[k] = { it: voci[k] };
    for (const l of altre) {
      const x = j?.[k]?.[l];
      if (typeof x === "string" && x.trim()) out[k][l] = x.trim().slice(0, max);
    }
  }
  return out;
}

/** Testo fisso per avere premi nello stesso stile della collezione (prompt-modello). */
export const STILE_PREMIO = {
  emblema: "a circular emblem badge, game achievement icon",
  medaglia: "a round medal with ribbon, game achievement icon",
  trofeo: "an ornate trophy statuette, game achievement icon",
  coppa: "an ornate two-handled cup trophy, game achievement icon",
  traguardo: "a glowing milestone crest, game achievement icon",
  bundle: "a treasure bundle of magical items arranged together, shop offer illustration",
};
/** Sfondi del profilo e ritratti: immagini piene (niente sfondo tolto), nello stile del gioco. */
export const STILE_SCENA = {
  sfondo: "Vertical phone wallpaper for a cosmic word-puzzle game profile, painterly fantasy illustration, calm empty lower third, no people unless asked, no text, no letters, no watermark.",
  ritratto: "Square avatar portrait for a cosmic puzzle game, single character centered and filling the frame, polished 3D painterly render, deep indigo background with violet glow and gold sparkles, no text, no letters, no watermark.",
};
export const STILE_OGGETTO = "Single centered object, full object visible with margin around it, isolated on a plain pure black background, " +
  "polished 3D painterly render, deep indigo and violet with warm gold highlights, soft glow, crisp edges, no text, no letters, no numbers, no watermark.";
