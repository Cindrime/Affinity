import {salvaRegole,leggiRegistro,impostazioniApp} from './registro_regole.js';
import { verifica, valori } from './nuovi.js';
import { pulisciListino } from "./listino.js";
// «Modifica aspetto» (6/12/2026): dal pannello admin si cambia un'immagine o una scritta del gioco
// senza una nuova build. L'admin scrive cosa vuole, vede l'anteprima (immagini con FLUX sul pod,
// scritte con Workers AI), e se approva la nuova versione arriva a tutti i giocatori.
//
// Il gioco chiede GET /api/aspetto all'avvio: è il «manifesto» delle modifiche attive. Le immagini
// si scaricano da GET /api/aspetto/img/<impronta> (contenuto immutabile, si tiene in cache per sempre).
// Se una voce manca, la rete non c'è o il file non arriva, il gioco usa l'originale dentro l'app.
//
// Ogni voce può avere «dal» e «al» (ISO): i temi delle feste useranno lo stesso manifesto, con le date.
import { DurableObject } from "cloudflare:workers";
import * as Interruttori from "./interruttori.js";
import { ID_THUNDER } from "./cervello.js";
import { proposteStile, pulisciStile } from "./stile_scritte.js";
import { catalogoPubblico, immaginiCatalogo, operaCatalogo, traduci, STILE_PREMIO, STILE_OGGETTO, STILE_SCENA, TIPI_PREMIO, RARITA } from "./catalogo.js";
import { FESTE, ORIGINALI, POSTI, immaginiTemi, occasioni, operaTemi, passoTemi, pulisciTemi, romaGiorno, temiPubblici } from "./temi_feste.js";
import { musicaPubblica } from "./musica.js";

import { MODELLI_TESTO_APERTI as MODELLI_TESTO, testoRisposta } from "./modelli_aperti.js";
const MAX_IMMAGINE = 1500000; // byte: un valore del Durable Object arriva a 2 MB
const TIPI_IMMAGINE = new Set(["image/jpeg", "image/png", "image/webp"]);
const CHIAVE_IMMAGINE = /^assets\/[a-z0-9_\/.-]{3,160}\.(webp|png|jpg|jpeg)$/;
const CHIAVE_SCRITTA = /^[a-z0-9_.-]{2,80}$/;
const STILE = "Painterly cosmic fantasy illustration for the mobile word game Allusive: deep indigo and violet night sky, warm gold highlights, soft glow, elegant and readable, no text, no letters, no watermark.";

/** Colore dominante per rarità, così un premio Leggendario si riconosce a colpo d'occhio. */
const ACCENTI = {
  "Comune": "Silver-grey and soft lilac tones. ", "Non comune": "Mint green accents. ", "Rara": "Bright cyan accents. ",
  "Epica": "Rich purple accents. ", "Leggendaria": "Radiant gold accents. ", "Mitica": "Hot pink and magenta accents. ",
  "Infinity": "Iridescent pearl-white and prismatic accents. ",
};

const J = (x, status = 200, extra = {}) => Response.json(x, { status, headers: { "cache-control": "no-store", ...extra } });

/** Archivio delle modifiche: manifesto, immagini approvate e registro delle azioni. */
export class Aspetto extends DurableObject {
  async manifesto() {
    return (await this.ctx.storage.get("manifesto")) || { versione: 0, immagini: {}, scritte: {}, premi: {}, bundle: {}, regole: {}, testi: {} };
  }

  async fetch(req) {
    const u = new URL(req.url), st = this.ctx.storage;
    // funzioni nuove accese una volta sola (13/12/2026, eco/interruttori.js)
    if (!this.accesiFatti) {
      this.accesiFatti = true;
      if (this.env?.ASPETTO && !this.env.ECO_TEST) await Interruttori.accendiRegoleUnaVolta(st, (b) => this.fetch(new Request("https://x/approva-regola", { method: "POST", body: JSON.stringify(b) })));
    }
    if (u.pathname === "/manifesto") return Response.json(await this.manifesto());
    if (u.pathname === "/registro-regole") return J(await leggiRegistro(st));
    if (u.pathname === "/registro") return Response.json({ registro: (await st.get("registro")) || [] });
    if (u.pathname.startsWith("/img/")) {
      const v = await st.get("img:" + u.pathname.slice(5));
      if (!v) return new Response("non trovata", { status: 404 });
      return new Response(v.dati, { headers: { "content-type": v.tipo } });
    }
    // copertine e sfondi dei casi Detective (eco/copertine_casi.js): chiavi a parte, la pulizia delle img: non le tocca
    if (u.pathname.startsWith("/caso/")) {
      const v = await st.get("caso:" + u.pathname.slice(6));
      if (!v) return new Response("non trovata", { status: 404 });
      return new Response(v.dati, { headers: { "content-type": v.tipo } });
    }
    if (u.pathname === "/caso-togli" && req.method === "POST") {
      const { chiave } = await req.json();
      if (/^[a-z0-9-]{1,40}:(copertina|sfondo):(p[1-4])$/.test(chiave || "")) await st.delete("caso:" + chiave);
      return Response.json({ ok: true });
    }
    if (u.pathname === "/casi-indice" && req.method === "GET") return Response.json((await st.get("casiIndice")) || { fatte: {}, lavori: {} });
    if (u.pathname === "/casi-indice" && req.method === "POST") { await st.put("casiIndice", await req.json()); return Response.json({ ok: true }); }
    if (u.pathname === "/caso-salva" && req.method === "POST") {
      const meta = JSON.parse(decodeURIComponent(req.headers.get("x-meta") || "{}"));
      if (!/^[a-z0-9-]{1,40}:(copertina|sfondo)(:(p[1-4]|prima))?$/.test(meta.chiave || "")) return new Response("chiave", { status: 400 });
      await st.put("caso:" + meta.chiave, { dati: await req.arrayBuffer(), tipo: meta.tipo, quando: Date.now(), prompt: meta.prompt || "" });
      return Response.json({ ok: true });
    }
    if (req.method !== "POST") return new Response("no", { status: 405 });
    // per le immagini i byte sono il corpo e il resto sta nell'intestazione x-meta
    const meta = req.headers.get("x-meta");
    const b = meta ? { ...JSON.parse(decodeURIComponent(meta)), dati: await req.arrayBuffer() } : await req.json();
    const m = await this.manifesto(), ora = new Date().toISOString();
    const finestra = {};
    for (const k of ["dal", "al"]) if (typeof b[k] === "string" && !isNaN(Date.parse(b[k]))) finestra[k] = new Date(b[k]).toISOString();
    let azione;
    if (u.pathname === "/carica-immagine") {
      // immagine del catalogo (premio, skin, bundle): si salva subito, la voce la userà al salvataggio
      await st.put("img:" + b.impronta, { dati: b.dati, tipo: b.tipo, quando: Date.now() });
      return Response.json({ ok: true, impronta: b.impronta });
    }
    let idCatalogo;
    if (u.pathname === "/regole-nuovi") {
      if (!verifica(b)) return J({errore:"Dati non validi"},400);
      for (const [k,valore] of Object.entries(b.campi)) {
        const vecchia=m.regole?.[k];
        (m.regole ??= {})[k]={...vecchia,valore,quando:ora,chi:"admin"};
      }
      azione="Regole nuovi giocatori "+Object.keys(b.campi).join(", ");
    } else if (u.pathname.startsWith("/temi-")) {
      // temi delle feste (eco/temi_feste.js): li prepara da solo il cron
      const [a, errore] = operaTemi(m, u.pathname, b, ora);
      if (errore) return Response.json({ errore }, { status: errore === "non trovato" ? 404 : 400 });
      azione = a;
    } else if (u.pathname.startsWith("/catalogo-")) {
      const [a, errore, id] = operaCatalogo(m, u.pathname, b, ora);
      if (errore) return Response.json({ errore }, { status: errore === "non trovato" ? 404 : 400 });
      azione = a;
      idCatalogo = id;
    } else if (u.pathname === "/approva-immagine") {
      // l'immagine arriva già decodificata (ArrayBuffer) dal Worker; l'impronta ne identifica il contenuto
      await st.put("img:" + b.impronta, { dati: b.dati, tipo: b.tipo });
      m.immagini[b.chiave] = { v: b.impronta, tipo: b.tipo, quando: ora, chi: b.chi, prompt: b.prompt || "", ...finestra };
      azione = "immagine " + b.chiave;
    } else if (u.pathname === "/approva-scritta") {
      m.scritte[b.chiave] = { testo: b.testo, quando: ora, chi: b.chi, prompt: b.prompt || "", ...(b.stile ? { stile: b.stile } : {}), ...finestra };
      azione = "scritta " + b.chiave + " → «" + b.testo + "»" + (b.stile ? " · stile " + b.stile.nome : "");
    } else if (u.pathname === "/approva-regola") {
      // regole numeriche e interruttori (regole) e traduzioni/testi corretti dal server (testi)
      const g = b.tipo === "testo" ? (m.testi ||= {}) : (m.regole ||= {});
      g[b.chiave] = { valore: b.valore, quando: ora, chi: b.chi, ...finestra };
      azione = (b.tipo === "testo" ? "testo " : "regola ") + b.chiave + " → " + JSON.stringify(b.valore).slice(0, 120);
    } else if (u.pathname === "/ripristina") {
      const gruppo = b.tipo === "scritta" ? m.scritte : b.tipo === "regola" ? (m.regole ||= {}) : b.tipo === "testo" ? (m.testi ||= {}) : m.immagini;
      if (!gruppo[b.chiave]) return Response.json({ ok: true, gia: true, manifesto: m });
      delete gruppo[b.chiave];
      azione = "ripristinato l'originale di " + b.chiave;
    } else return new Response("no", { status: 404 });
    pulisciTemi(m);
    m.versione = (m.versione || 0) + 1;
    m.aggiornato = ora;
    if (u.pathname === "/regole-nuovi" || b.tipo === "regola" || u.pathname === "/approva-regola")
      await st.transaction(tx=>salvaRegole(tx,"manifesto",m,"regole",{...valori(),...impostazioniApp()},x=>({...valori(x.regole),...impostazioniApp(x.regole)})));
    else await st.put("manifesto", m);
    // le immagini non più usate si cancellano (il registro tiene solo il testo); quelle del catalogo
    // appena caricate (meno di un giorno) restano, perché la bozza che le userà può ancora arrivare
    const usate = new Set([...Object.values(m.immagini).map((x) => x.v), ...immaginiCatalogo(m), ...immaginiTemi(m), ...immaginiRegole(m.regole)]);
    const giorno = Date.now() - 86400000;
    for (const [k, v] of await st.list({ prefix: "img:" })) if (!usate.has(k.slice(4)) && !(v.quando > giorno)) await st.delete(k);
    if (azione) {
      const registro = (await st.get("registro")) || [];
      registro.unshift({ quando: ora, chi: b.chi || "automatico", azione });
      await st.put("registro", registro.slice(0, 60));
    }
    return Response.json({ ok: true, manifesto: m, id: idCatalogo });
  }
}

const archivio = (env) => env.ASPETTO.get(env.ASPETTO.idFromName("aspetto"));

/** Voci del manifesto attive adesso (le altre restano salvate ma il gioco non le vede). */
export function attive(m, ora = Date.now(), lingua = "it") {
  const filtra = (o) => Object.fromEntries(Object.entries(o || {}).filter(([, x]) =>
    (!x.dal || Date.parse(x.dal) <= ora) && (!x.al || Date.parse(x.al) > ora)));
  return { versione: m.versione || 0, immagini: filtra(m.immagini), scritte: filtra(m.scritte), regole: filtra(m.regole), testi: filtra(m.testi), ...catalogoPubblico(m, ora), temi: temiPubblici(m, ora, lingua), musica: musicaPubblica(ora) };
}

async function impronta(buf) {
  const h = new Uint8Array(await crypto.subtle.digest("SHA-256", buf));
  return Array.from(h.slice(0, 12), (b) => b.toString(16).padStart(2, "0")).join("");
}

function daBase64(s) {
  const bin = atob(s);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

/** Il formato vero dell'immagine, dai primi byte (non ci si fida del nome). */
function tipoDaByte(b) {
  if (b[0] === 0xff && b[1] === 0xd8) return "image/jpeg";
  if (b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47) return "image/png";
  if (b[0] === 0x52 && b[1] === 0x49 && b[8] === 0x57 && b[9] === 0x45) return "image/webp";
  // mp4: «ftyp» dal quarto byte (sfondi animati del catalogo, video LTX)
  if (b[4] === 0x66 && b[5] === 0x74 && b[6] === 0x79 && b[7] === 0x70) return "video/mp4";
  return null;
}


async function chiediAI(env, prompt, maxToken = 400) {
  if (!env.AI) return null;
  for (const modello of MODELLI_TESTO) {
    try {
      const r = await env.AI.run(modello, { messages: [{ role: "user", content: prompt }], max_tokens: maxToken, temperature: 0.8 });
      const t = testoRisposta(r);
      if (t) return t;
    } catch (e) { console.log("ASPETTO_AI", modello, String(e)); }
  }
  return null;
}

function json(testo) {
  if (!testo) return null;
  const a = testo.indexOf("{"), z = testo.lastIndexOf("}");
  if (a < 0 || z < a) return null;
  try { return JSON.parse(testo.slice(a, z + 1)); } catch (e) { return null; }
}

/** La richiesta dell'admin (in italiano) diventa un prompt inglese per FLUX, senza passare da Mira. */
export { chiediAI, json as jsonAI, daBase64, tipoDaByte, impronta };

export async function promptImmagine(env, richiesta, { stile = true, descrizione = "", oggetto = "", rarita = "" } = {}) {
  const t = await chiediAI(env,
    "You write prompts for the FLUX image model. Turn this request (it may be in Italian) into one English prompt, " +
    "max 70 words, concrete visual description only, no text or letters in the image. " +
    (descrizione ? "The image is used in the game as: " + descrizione + ". " : "") +
    'Reply only with JSON {"prompt": "..."}.\nRequest: ' + richiesta, 300);
  const p = (json(t)?.prompt || "").toString().trim() || richiesta;
  // premi e bundle: sempre lo stesso modello (forma, sfondo nero da togliere, colori della rarità)
  if (STILE_PREMIO[oggetto]) return (STILE_PREMIO[oggetto] + ": " + p + ". " + (ACCENTI[rarita] || "") + STILE_OGGETTO).slice(0, 1400);
  if (STILE_SCENA[oggetto]) return (p + ". " + (ACCENTI[rarita] || "") + STILE_SCENA[oggetto]).slice(0, 1400);
  return (stile ? p + " " + STILE : p).slice(0, 1400);
}

/** Tre proposte per una scritta del gioco. */
export async function proposteScritta(env, { originale, attuale, richiesta, dove, max }) {
  const lim = Math.max(4, Math.min(+max || 40, 200));
  const t = await chiediAI(env,
    "Sei l'autore dei testi di Allusive, un gioco di parole per iPhone in italiano (stile elegante, cosmico, caldo, mai volgare). " +
    "Devi riscrivere una scritta del gioco.\n" +
    "Dove appare: " + (dove || "nel gioco") + "\nTesto originale: «" + originale + "»\n" +
    (attuale && attuale !== originale ? "Testo attuale: «" + attuale + "»\n" : "") +
    "Cosa vuole l'admin: " + richiesta + "\n" +
    "Regole: al massimo " + lim + " caratteri per proposta, stesso uso delle maiuscole dell'originale, niente virgolette, niente emoji se l'originale non ne ha.\n" +
    'Rispondi solo con JSON {"proposte": ["...", "...", "..."]} con 3 proposte diverse.', 400);
  const lista = json(t)?.proposte;
  if (!Array.isArray(lista)) return [];
  const viste = new Set();
  return lista.map((x) => String(x || "").replace(/^[«"'“]+|[»"'”]+$/g, "").trim())
    .filter((x) => x && x.length <= lim && !viste.has(x) && viste.add(x)).slice(0, 3);
}

/** Immagine da FLUX sul pod di Mira (stesso gateway delle immagini di Mira, coda a bassa priorità). */
// sfondo: lavoro automatico (copertine dei casi) che non deve contare come uso della macchina
// né tenerla accesa; sveglia(ultimoUso) decide se la macchina è già sveglia per qualcun altro.
export async function immaginePod(env, corpo, { sfondo = false, sveglia = null, video = false } = {}) {
  if (!env.AEHTRA_CHATPOD) return { errore: "Le immagini non sono collegate a questo server.", status: 503 };
  let pod;
  try { pod = await env.AEHTRA_CHATPOD.attuale(sfondo ? { sfondo: true } : undefined); } catch (e) { pod = null; }
  if (!pod) return { errore: "Il pod è spento o in preparazione: le immagini non sono disponibili adesso.", status: 503 };
  if (sveglia && !sveglia(pod.ultimoUso)) return { errore: "La macchina non è in uso: le immagini di fondo aspettano.", status: 503, riposo: true };
  const thunder = pod.provider === "thunder" && ID_THUNDER.test(String(pod.id));
  if (!thunder && !/^[a-z0-9]{1,40}$/.test(String(pod.id))) return { errore: "Pod non valido.", status: 503 };
  if (!pod.token) return { errore: "Questo pod non accetta richieste di immagini dal gioco.", status: 503 };
  const host = thunder ? pod.id + "-8000.thundercompute.net" : pod.id + "-8000.proxy.runpod.net";
  let r;
  try {
    r = await (env.FETCH_POD || fetch)("https://" + host + (video ? "/v1/surrexi2/video" : "/v1/surrexi2/immagini"), {
      method: "POST", redirect: "manual", body: JSON.stringify(corpo),
      headers: { "content-type": "application/json", "x-surrexi2-token": pod.token },
      signal: AbortSignal.timeout(175000),
    });
  } catch (e) { return { errore: "Il pod non risponde: riprova tra poco.", status: 503 }; }
  if (r.status === 404 && !corpo.lavoro) return { errore: video ? "I video non sono attivi su questa macchina." : "Le immagini non sono ancora attive su questo pod.", status: 503 };
  const j = await r.json().catch(() => ({}));
  if (r.status === 202) return { lavoro: j.lavoro, davanti: j.davanti || 0, status: 202 };
  if (video) {
    if (!r.ok || !j.video) return { errore: j.errore || j.detail || "Video non riuscito: riprova.", status: r.status >= 400 ? r.status : 502 };
    return { video: j.video, seme: j.seme, ms: j.ms, status: 200 };
  }
  if (!r.ok || !j.immagine) return { errore: j.errore || j.detail || "Immagine non riuscita: riprova.", status: r.status >= 400 ? r.status : 502 };
  return { immagine: j.immagine, seme: j.seme, ms: j.ms, status: 200 };
}

const mult16 = (x) => Math.max(256, Math.min(1536, Math.round(x / 16) * 16));

/** Copia di prezzi e premi nel Durable Object Utenti (null = tornano quelli di base). Restituisce l'errore o null. */
async function copiaListino(env, listino) {
  if (!env.UTENTI) return null;
  try {
    const r = await env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(new Request("https://x/api/acc/admin-listino", {
      method: "POST", body: JSON.stringify({ listino }), headers: { "x-admin": String(env.AFFINITY_TOKEN || "") } }));
    return r.ok ? null : "Prezzi non salvati sul server delle monete: riprova.";
  } catch (e) {
    return "Server delle monete non raggiungibile: riprova.";
  }
}

/** Spazio di una regola: avvisi della Home e pagine create dal pannello hanno testi in 6 lingue. */
export function limiteRegola(chiave) {
  if (chiave.startsWith("pagina.")) return 12000;
  if (chiave.startsWith("avviso.")) return 4000;
  return 2000;
}

/** Immagini caricate dal pannello e usate dalle pagine (campo `img` dentro le regole): non si cancellano. */
export function immaginiRegole(x, out = []) {
  if (Array.isArray(x)) for (const v of x) immaginiRegole(v, out);
  else if (x && typeof x === "object")
    for (const [k, v] of Object.entries(x)) {
      if (k === "img" && typeof v === "string" && /^[0-9a-f]{24}$/.test(v)) out.push(v);
      else immaginiRegole(v, out);
    }
  return out;
}

/** Rotte pubbliche (/api/aspetto) e del pannello admin (/api/gestione/aspetto*). */
export async function rotteAspetto(req, env, ctx) {
  const u = new URL(req.url), p = u.pathname;
  if (!env.ASPETTO) return J({ errore: "Modifica aspetto non attiva su questo server." }, 503);
  // ---- pubbliche: il gioco legge il manifesto e scarica le immagini
  if (p === "/api/aspetto") {
    const m = await (await archivio(env).fetch(new Request("https://x/manifesto"))).json();
    const lingua = u.searchParams.get("lingua")?.toLowerCase().split("-")[0];
    return J(attive(m, Date.now(), lingua), 200, { "cache-control": "public, max-age=60" });
  }
  if (p.startsWith("/api/aspetto/img/")) {
    const id = p.slice("/api/aspetto/img/".length);
    if (!/^[0-9a-f]{24}$/.test(id)) return new Response("no", { status: 404 });
    const cache = typeof caches !== "undefined" ? caches.default : null;
    const k = new Request(u.origin + p);
    const vista = cache && (await cache.match(k));
    if (vista) return vista;
    const r = await archivio(env).fetch(new Request("https://x/img/" + id));
    if (!r.ok) return new Response("non trovata", { status: 404, headers: { "cache-control": "no-store" } });
    const out = new Response(r.body, { headers: { "content-type": r.headers.get("content-type"), "cache-control": "public, max-age=31536000, immutable" } });
    if (cache && ctx && ctx.waitUntil) ctx.waitUntil(cache.put(k, out.clone()));
    return out;
  }
  // ---- admin
  const io = await env.UTENTI.get(env.UTENTI.idFromName("utenti")).fetch(new Request("https://x/api/acc/io", { headers: { authorization: req.headers.get("authorization") || "" } }));
  const chi = io.ok ? await io.json() : null;
  if (!chi || !chi.profilo || !chi.profilo.admin) return J({ errore: "Solo per gli admin." }, 403);
  const admin = chi.profilo.nick;
  const cosa = p.slice("/api/gestione/".length);
  if (cosa === "aspetto-temi" && req.method === "GET") {
    // il calendario dei prossimi 12 mesi con lo stato di ogni tema (per guardare, non serve fare nulla)
    const m = await (await archivio(env).fetch(new Request("https://x/manifesto"))).json();
    const temi = occasioni(romaGiorno(new Date()), 366).map((x) => {
      const t = (m.temi || {})[x.id];
      return { id: x.id, nome: x.festa.nome, inizio: x.inizio, fine: x.fine, luce: x.festa.luce, accento: x.festa.accento, effetto: x.festa.effetto,
        stato: t ? (t.sospeso ? "sospeso" : t.stato) : "in attesa", immagini: t ? t.immagini : {}, posti: POSTI };
    });
    return J({ temi, feste: FESTE.map((f) => f.id) });
  }
  if (cosa === "aspetto") {
    const a = archivio(env);
    const m = await (await a.fetch(new Request("https://x/manifesto"))).json();
    const reg = await (await a.fetch(new Request("https://x/registro"))).json();
    return J({ manifesto: m, registro: reg.registro });
  }
  if (req.method !== "POST") return J({ errore: "Usa POST." }, 405);
  const testo = await req.text();
  if (testo.length > 2200000) return J({ errore: "Immagine troppo grande." }, 413);
  let b; try { b = JSON.parse(testo || "{}"); } catch (e) { return J({ errore: "Dati non validi." }, 400); }

  if (cosa === "aspetto-genera-immagine") {
    if (typeof b.lavoro === "string") {
      if (!/^[0-9a-f]{12}$/.test(b.lavoro)) return J({ errore: "Lavoro non valido." }, 400);
      const r = await immaginePod(env, { lavoro: b.lavoro });
      return J(r, r.status);
    }
    const richiesta = String(b.prompt || "").trim();
    if (richiesta.length < 3 || richiesta.length > 800) return J({ errore: "Scrivi cosa vuoi nell'immagine (da 3 a 800 caratteri)." }, 400);
    const larghezza = mult16(+b.larghezza || 1024), altezza = mult16(+b.altezza || 1024);
    const oggetto = STILE_PREMIO[b.oggetto] || STILE_SCENA[b.oggetto] ? b.oggetto : "";
    const prompt = await promptImmagine(env, richiesta, { stile: b.stile !== false, descrizione: String(b.descrizione || "").slice(0, 200), oggetto, rarita: RARITA.includes(b.rarita) ? b.rarita : "" });
    // riscrivi:false = il prompt è già pronto, così la richiesta non passa da Mira (llama-server)
    const corpo = { prompt, larghezza, altezza, riscrivi: false };
    if (Number.isInteger(b.seme)) corpo.seme = b.seme;
    // premi e skin: sfondo tolto sul pod (rembg); skin: si parte dall'immagine originale del personaggio
    if ((oggetto && !STILE_SCENA[oggetto]) || b.trasparente === true) corpo.trasparente = true;
    if (typeof b.base === "string" && b.base.length > 100) {
      if (b.base.length > 1400000) return J({ errore: "Immagine di partenza troppo grande." }, 413);
      corpo.base = b.base;
      corpo.forza = Math.max(0.2, Math.min(0.95, +b.forza || 0.55));
    }
    const r = await immaginePod(env, corpo);
    return J({ ...r, prompt }, r.status);
  }
  if (cosa === "studio-genera-video") {
    // sfondo animato (fase 2 dello Studio): LTX-Video sulla A100, solo lì; parte da un'immagine già fatta
    if (typeof b.lavoro === "string") {
      if (!/^[0-9a-f]{12}$/.test(b.lavoro)) return J({ errore: "Lavoro non valido." }, 400);
      const r = await immaginePod(env, { lavoro: b.lavoro }, { video: true });
      if (r.status === 200 && r.video && r.video.length > MAX_IMMAGINE * 4 / 3) return J({ errore: "Il video è troppo pesante (oltre 1,5 MB): riprova più corto." }, 413);
      return J(r, r.status);
    }
    if (typeof b.immagine !== "string" || b.immagine.length < 100 || b.immagine.length > 1400000) return J({ errore: "Serve l'immagine da animare." }, 400);
    const richiesta = String(b.prompt || "").trim().slice(0, 600);
    // prova del 7/12: con «pulsa» la stella diventava enorme; così ogni cosa resta com'è e si muove poco
    const movimento = "Subtle ambient loop of the same picture: only small natural motion (falling snow, twinkling stars, soft shimmer, drifting mist). " +
      "Every object keeps exactly the same size, shape and position, nothing grows or zooms, static camera, no camera movement, no new objects, no text";
    const corpo = { prompt: (richiesta ? richiesta + ". " : "") + movimento, riscrivi: false, immagine: b.immagine,
      larghezza: 576, altezza: 1024, secondi: Math.max(2, Math.min(3, +b.secondi || 2.5)),
      // avanti e indietro: finisce dove comincia (loop senza scatti) e si allontana meno dall'immagine;
      // qualità 5 per stare sotto 1,5 MB (con la neve un video da 4 s a qualità 6 era 1,5 MB)
      ciclo: true, qualita: 5 };
    const r = await immaginePod(env, corpo, { video: true });
    return J(r, r.status);
  }
  if (cosa.startsWith("studio-")) return rotteCatalogo(env, cosa, b, admin);
  if (cosa === "aspetto-tema-azione") {
    if (!/^[a-z]+-\d{4}$/.test(String(b.id || ""))) return J({ errore: "Tema non valido." }, 400);
    if (b.azione === "prepara") return J(await cronTemi(env, Date.now(), { tempo: 0 }));
    const r = await archivio(env).fetch(new Request("https://x/temi-azione", { method: "POST", body: JSON.stringify({ id: b.id, azione: b.azione, posto: b.posto, chi: admin }) }));
    return J(await r.json(), r.status);
  }
  if (cosa === "aspetto-genera-stile") {
    // lo STILE della scritta (le parole restano): 3 proposte di colori, bagliore, carattere, effetto
    const testoScritta = String(b.testo || "").slice(0, 200), richiesta = String(b.prompt || "").trim();
    if (!testoScritta || richiesta.length < 3 || richiesta.length > 500) return J({ errore: "Scrivi che stile vuoi (es. tema natalizio)." }, 400);
    const stili = await proposteStile((p, n) => chiediAI(env, p, n), { testo: testoScritta, richiesta, dove: String(b.dove || "").slice(0, 200) });
    return J({ stili });
  }
  if (cosa === "aspetto-genera-scritta") {
    const originale = String(b.originale || "").slice(0, 300), richiesta = String(b.prompt || "").trim();
    if (!originale || richiesta.length < 3 || richiesta.length > 500) return J({ errore: "Scrivi cosa vuoi cambiare nella scritta." }, 400);
    const proposte = await proposteScritta(env, { originale, attuale: String(b.attuale || ""), richiesta, dove: String(b.dove || "").slice(0, 200), max: b.max });
    if (!proposte.length) return J({ errore: "Il modello non ha dato proposte valide: riprova o scrivila tu." }, 502);
    return J({ proposte });
  }
  if (cosa === "aspetto-approva") {
    const chiave = String(b.chiave || "");
    const extra = { chi: admin, prompt: String(b.prompt || "").slice(0, 800), dal: b.dal, al: b.al };
    if (b.tipo === "scritta") {
      const t = String(b.testo || "").trim();
      if (!CHIAVE_SCRITTA.test(chiave)) return J({ errore: "Scritta non valida." }, 400);
      if (!t || t.length > 300) return J({ errore: "La scritta deve avere da 1 a 300 caratteri." }, 400);
      const stile = b.stile == null ? null : pulisciStile(b.stile);
      if (b.stile != null && !stile) return J({ errore: "Stile non valido." }, 400);
      const r = await archivio(env).fetch(new Request("https://x/approva-scritta", { method: "POST", body: JSON.stringify({ ...extra, chiave, testo: t, ...(stile ? { stile } : {}) }) }));
      return J(await r.json(), r.status);
    }
    if (!CHIAVE_IMMAGINE.test(chiave) || chiave.includes("..")) return J({ errore: "Immagine non valida." }, 400);
    let dati; try { dati = daBase64(String(b.immagine || "")); } catch (e) { return J({ errore: "Immagine non leggibile." }, 400); }
    if (!dati.length || dati.length > MAX_IMMAGINE) return J({ errore: "Immagine vuota o troppo grande (massimo 1,5 MB)." }, 400);
    const tipo = tipoDaByte(dati);
    if (!tipo || !TIPI_IMMAGINE.has(tipo)) return J({ errore: "Formato non supportato (serve JPEG, PNG o WebP)." }, 400);
    const meta = encodeURIComponent(JSON.stringify({ ...extra, chiave, tipo, impronta: await impronta(dati) }));
    const r = await archivio(env).fetch(new Request("https://x/approva-immagine", { method: "POST", body: dati, headers: { "x-meta": meta } }));
    return J(await r.json(), r.status);
  }
  if (cosa === "aspetto-regola") {
    // Regole dal server: {tipo:"regola", chiave:"tornei.secondiEnigma", valore:120} oppure
    // {tipo:"testo", chiave:"en|Parola del giorno", valore:"Word of the day"}; dal/al facoltativi.
    const tipo = b.tipo === "testo" ? "testo" : "regola", chiave = String(b.chiave || "");
    if (tipo === "regola" ? !/^[A-Za-z0-9_.:-]{1,80}$/.test(chiave) : !/^(it|en|es|pt|fr|de)\|.{1,300}$/s.test(chiave)) return J({ errore: "Chiave non valida." }, 400);
    const v = b.valore;
    const ok = tipo === "testo" ? typeof v === "string" && v.length >= 1 && v.length <= 400
      : (typeof v === "number" && isFinite(v)) || typeof v === "boolean" || (typeof v === "string" && v.length <= 300) || (v && typeof v === "object" && JSON.stringify(v).length <= limiteRegola(chiave));
    if (!ok) return J({ errore: "Valore non valido." }, 400);
    let valore = v;
    if (tipo === "regola" && chiave === "listino") {
      // prezzi e premi in monete: prima la copia che controlla le monete (Utenti), poi il manifesto per l'app
      valore = pulisciListino(v);
      if (!valore) return J({ errore: "Prezzi o premi non validi." }, 400);
      const e = await copiaListino(env, valore);
      if (e) return J({ errore: e }, 502);
    }
    const r = await archivio(env).fetch(new Request("https://x/approva-regola", { method: "POST", body: JSON.stringify({ tipo, chiave, valore, chi: admin, dal: b.dal, al: b.al }) }));
    return J(await r.json(), r.status);
  }
  if (cosa === "aspetto-ripristina") {
    if (b.tipo === "regola" && String(b.chiave || "") === "listino") {
      const e = await copiaListino(env, null);
      if (e) return J({ errore: e }, 502);
    }
    const r = await archivio(env).fetch(new Request("https://x/ripristina", { method: "POST", body: JSON.stringify({ tipo: ["scritta", "regola", "testo"].includes(b.tipo) ? b.tipo : "immagine", chiave: String(b.chiave || ""), chi: admin }) }));
    return J(await r.json(), r.status);
  }
  return J({ errore: "non trovato" }, 404);
}

/** Pannello «Premi, skin e bundle»: carica immagini, salva bozze, pubblica, ritira, traduce. */
async function rotteCatalogo(env, cosa, b, admin) {
  const a = archivio(env);
  const op = async (percorso, corpo) => {
    const r = await a.fetch(new Request("https://x" + percorso, { method: "POST", body: JSON.stringify({ ...corpo, chi: admin }) }));
    return J(await r.json(), r.status);
  };
  if (cosa === "studio-carica-immagine") {
    let dati; try { dati = daBase64(String(b.immagine || b.video || "")); } catch (e) { return J({ errore: "Immagine non leggibile." }, 400); }
    if (!dati.length || dati.length > MAX_IMMAGINE) return J({ errore: "File vuoto o troppo grande (massimo 1,5 MB)." }, 400);
    const tipo = tipoDaByte(dati);
    if (!tipo || !(TIPI_IMMAGINE.has(tipo) || (tipo === "video/mp4" && b.video))) return J({ errore: "Formato non supportato (serve JPEG, PNG, WebP o un video mp4)." }, 400);
    const meta = encodeURIComponent(JSON.stringify({ tipo, impronta: await impronta(dati) }));
    const r = await a.fetch(new Request("https://x/carica-immagine", { method: "POST", body: dati, headers: { "x-meta": meta } }));
    return J(await r.json(), r.status);
  }
  if (cosa === "studio-salva-premio") {
    if (b.voce && TIPI_PREMIO[b.voce.tipo] === undefined) return J({ errore: "Tipo di premio non valido." }, 400);
    return op("/catalogo-salva-premio", { id: b.id, voce: b.voce });
  }
  if (cosa === "studio-salva-bundle") return op("/catalogo-salva-bundle", { id: b.id, voce: b.voce });
  if (cosa === "studio-stato") return op(b.bundle ? "/catalogo-stato-bundle" : "/catalogo-stato", { id: String(b.id || ""), stato: b.stato });
  if (cosa === "studio-elimina") return op(b.bundle ? "/catalogo-elimina-bundle" : "/catalogo-elimina", { id: String(b.id || "") });
  if (cosa === "studio-traduci") {
    // nome/come/descrizione dello Studio, oppure i campi di avvisi e pagine (titolo, testo, tasto)
    const campi = {};
    for (const k of ["nome", "come", "descrizione", "titolo", "testo", "tasto"]) if (typeof b[k] === "string") campi[k] = b[k];
    const t = await traduci((p, n) => chiediAI(env, p, n), campi, { max: 500 });
    if (!t) return J({ errore: "Traduzione non riuscita: riprova o scrivile tu." }, 502);
    return J({ traduzioni: t });
  }
  return J({ errore: "non trovato" }, 404);
}

/** Lavoro automatico dei temi delle feste: un passo a ogni giro del cron (ogni 15 minuti). */
export async function cronTemi(env, ora = Date.now(), { tempo = 240000, attesa = 15000 } = {}) {
  if (!env.ASPETTO) return { fatto: "aspetto non attivo" };
  const a = archivio(env);
  const dip = {
    manifesto: async () => (await a.fetch(new Request("https://x/manifesto"))).json(),
    opera: async (percorso, corpo) => {
      const r = await a.fetch(new Request("https://x" + percorso, { method: "POST", body: JSON.stringify({ ...corpo, chi: "automatico" }) }));
      const j = await r.json().catch(() => ({}));
      return j.manifesto || (await dip.manifesto());
    },
    salvaImmagine: async (dati) => {
      const tipo = tipoDaByte(dati) || "image/jpeg", id = await impronta(dati);
      const meta = encodeURIComponent(JSON.stringify({ tipo, impronta: id }));
      await a.fetch(new Request("https://x/carica-immagine", { method: "POST", body: dati, headers: { "x-meta": meta } }));
      return id;
    },
    // in sottofondo come le copertine dei casi: non tiene accesa la A100 e parte solo se qualcuno ha
    // usato Mira negli ultimi 10 minuti (il ritiro di un lavoro già in coda invece va sempre)
    immaginePod: (corpo) => immaginePod(env, corpo, corpo.lavoro ? { sfondo: true }
      : { sfondo: true, sveglia: (u) => typeof u === "number" && Date.now() - u < 10 * 60000 }),
    originale: async (nome) => {
      try {
        const r = await fetch(ORIGINALI + nome + ".webp", { signal: AbortSignal.timeout(15000) });
        return r.ok ? await r.arrayBuffer() : null;
      } catch (e) { return null; }
    },
  };
  // più passi nello stesso giro (fino a ~4 minuti): così un tema è pronto in meno di un'ora, non in mezza giornata
  const inizio = Date.now();
  let esito = { fatto: "niente da fare" };
  try {
    for (;;) {
      esito = await passoTemi(env, dip, ora);
      if (esito.fatto !== "niente da fare") console.log("TEMI", JSON.stringify(esito));
      const avanti = ["in coda", "immagine pronta", "scritte trovate, si rifà", "tenuta l'ultima"].includes(esito.fatto);
      if (!avanti || Date.now() - inizio + attesa > tempo) return esito;
      if (esito.fatto === "in coda") await new Promise((r) => setTimeout(r, attesa));
    }
  } catch (e) {
    console.log("TEMI errore", String(e));
    return { fatto: "errore", errore: String(e) };
  }
}
