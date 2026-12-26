// Allusive Party (19/12/2026): server delle serate con TV e telefoni.
// Una serata = un Durable Object «Party» col nome "party:<codice>" (5 cifre). La TV e i telefoni si collegano
// con un WebSocket (stato in tempo reale); se il WebSocket non va (vecchie smart TV, reti strane) le pagine
// usano le stesse azioni via HTTP ogni secondo. Regole e mattoni dei round: eco/party_motore.js.
// Contenuti delle serate: party/formati.json (guida: party/LEGGIMI.md).
// Interruttore nel pannello admin: «Allusive Party (serate con TV)» = funzioni.party_tv (acceso).
import { DurableObject } from "cloudflare:workers";
import base from "../party/formati.json" with { type: "json" };
import { conMaratone } from "./party_scalette.js";
import { segna } from "./party_missioni.js";
import * as M from "./party_motore.js";
import { riprendiAsta } from "./party_asta.js";
import { enigmi, inLingua, rispostaEsatta } from "./percorsi.js";
import { valutaIpotesi } from "./utenti.js";
import { percentualeTorneo } from "./affinita.js";
import { percentualeConMira, regolaAccesa } from "./affinita_mira.js";
import { percentualeTesto } from "./composti.js";

export const CHIAVE_PARTY = "funzioni.party_tv";
const CHIAVE_ASTA = "funzioni.party_asta";
const formati = conMaratone(base);
const senzaAsta = { ...formati, serate: formati.serate.filter(x => x.id !== "asta") };
const catalogo = acceso => acceso ? formati : senzaAsta;
const SCADE = 6 * 3600 * 1000;       // una serata ferma da 6 ore si cancella
const PRESENTE = 15000;              // chi usa l'HTTP è «presente» se si è fatto sentire negli ultimi 15 s
const J = (x, status = 200) => Response.json(x, { status, headers: { "cache-control": "no-store" } });
const casuale = (n = 16) => [...crypto.getRandomValues(new Uint8Array(n))].map((b) => b.toString(16).padStart(2, "0")).join("");

// ---------------------------------------------------------------- servizi del motore (parole e affinità di Allusive)
const ENIGMI_PARTY = () => [...enigmi.values()].filter((e) => typeof e.parola === "string" && Array.isArray(e.indizi) && e.indizi.length >= 3);
export function servizi(env) {
  return {
    async enigma({ usati = [], lingua = "it", difficolta, rnd = Math.random }) {
      let tutti = ENIGMI_PARTY().filter((e) => !usati.includes(e.id));
      if (lingua !== "it") tutti = tutti.filter((e) => inLingua(e, lingua) !== e);
      const diff = difficolta === "facile" ? "easy" : difficolta === "difficile" ? "hard" : difficolta === "normale" ? "normal" : null;
      // «difficile» comprende anche gli esperti
      const filtrati = diff ? tutti.filter((e) => e.difficolta === diff || (diff === "hard" && ["expert", "legendary"].includes(e.difficolta))) : tutti;
      const lista = filtrati.length ? filtrati : tutti;
      if (!lista.length) return null;
      const e = lista[Math.floor(rnd() * lista.length)], v = inLingua(e, lingua);
      return { id: e.id, parola: v.parola, forme: [v.parola, ...(v.forme || [])], indizi: v.indizi };
    },
    async valuta({ enigma: id, parola, lingua = "it" }) {
      const e = enigmi.get(id);
      if (!e) return null;
      try {
        if (lingua === "it") { const v = await valutaIpotesi(env, e, parola); return { pct: v.punteggio, esatta: !!v.esatta }; }
        const v = inLingua(e, lingua);
        if (rispostaEsatta([v.parola, ...(v.forme || [])], parola, lingua)) return { pct: 100, esatta: true };
        const esatta = (p) => rispostaEsatta([v.parola, ...(v.forme || [])], p, lingua);
        return { pct: await percentualeTesto(env, lingua, id, parola, (p) => percentualeConMira(env, lingua, id, p, null), esatta), esatta: false };
      } catch (err) { console.log("PARTY_VALUTA", String(err)); return null; }
    },
    async vicinanza({ a, b, lingua = "it" }) {
      if (lingua !== "it") return null;
      // anche fra due composti: vale il legame più forte fra le loro parole
      try { return await percentualeTesto(env, lingua, null, a, (x) => percentualeTesto(env, lingua, null, b, (y) => x === y ? 100 : percentualeTorneo(env, x, y))); } catch { return null; }
    },
  };
}

// ---------------------------------------------------------------- rotte pubbliche /api/party/*
const create = new Map(); // ip → [istanti]: massimo 20 serate all'ora per indirizzo
export async function rottaParty(req, env) {
  const url = new URL(req.url), p = url.pathname;
  if (p === "/api/party/config") return J({ attivo: await regolaAccesa(env, CHIAVE_PARTY), serate: catalogo(await regolaAccesa(env, CHIAVE_ASTA)).serate.map((s) => ({ id: s.id, nome: s.nome, durata: s.durata })) });
  if (p === "/api/party/crea" && req.method === "POST") {
    if (!(await regolaAccesa(env, CHIAVE_PARTY))) return J({ errore: "Allusive Party è in pausa. Riprova più tardi." }, 403);
    const ip = req.headers.get("cf-connecting-ip") || "?", ora = Date.now();
    const mie = (create.get(ip) || []).filter((t) => ora - t < 3600000);
    if (mie.length >= 20) return J({ errore: "Troppe serate create: riprova tra un po'." }, 429);
    for (let i = 0; i < 12; i++) {
      const codice = String(10000 + Math.floor(Math.random() * 90000));
      const r = await env.PARTY.get(env.PARTY.idFromName("party:" + codice)).fetch(new Request("https://party/init", { method: "POST", body: JSON.stringify({ codice }) }));
      if (r.status === 409) continue;
      mie.push(ora); create.set(ip, mie);
      return r;
    }
    return J({ errore: "Non trovo un codice libero, riprova." }, 503);
  }
  const m = p.match(/^\/api\/party\/(\d{5})\/(ws|stato|azione)$/);
  if (!m) return J({ errore: "Non trovato." }, 404);
  const fuori = new URL("https://party/" + m[2]);
  fuori.search = url.search;
  return env.PARTY.get(env.PARTY.idFromName("party:" + m[1])).fetch(new Request(fuori, req));
}

// ---------------------------------------------------------------- una serata
export class Party extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.coda = Promise.resolve();
    this.servizi = servizi(env);
  }
  adesso() { return Date.now(); }
  // una cosa alla volta: le risposte che arrivano insieme non si pestano i piedi
  inFila(fn) { const r = this.coda.then(fn); this.coda = r.catch(() => {}); return r; }
  async stato() { if (this.s === undefined) this.s = (await this.ctx.storage.get("s")) || null; return this.s; }
  async salva() {
    const s = this.s;
    s.toccata = this.adesso();
    await this.ctx.storage.put("s", s);
    await this.programma(s.toccata);
  }
  programma(ora) {
    // Lo stesso allarme avanza gli indizi anche se nessuno scrive sul telefono.
    const s = this.s, limite = s.toccata + SCADE;
    const prossima = s.scadenza != null && s.fase !== "fine" ? M.prossimoAvviso(s, ora) : limite;
    return this.ctx.storage.setAlarm(Math.min(prossima, limite));
  }
  ctxMotore() { return { formati: catalogo(this.s.astaAttiva !== false), ora: this.adesso(), rnd: Math.random, servizi: this.servizi }; }
  presenze() {
    const s = this.s, ora = this.adesso();
    const conWs = new Set(this.ctx.getWebSockets().map((w) => w.deserializeAttachment?.()?.id).filter(Boolean));
    for (const g of s.giocatori) g.online = conWs.has(g.id) || ora - (g.visto || 0) < PRESENTE;
  }
  vistaPer(id) {
    const g = id && this.s.giocatori.find((x) => x.id === id);
    return M.vista(this.s, g || null, catalogo(this.s.astaAttiva !== false), this.adesso());
  }
  trasmetti() {
    for (const ws of this.ctx.getWebSockets()) {
      const a = ws.deserializeAttachment?.() || {};
      if (!a.ruolo) continue;
      try { ws.send(JSON.stringify({ t: "stato", stato: this.vistaPer(a.id) })); } catch { /* chiuso */ }
    }
  }

  async fetch(req) {
    const url = new URL(req.url);
    if (url.pathname === "/init") return this.inFila(async () => {
      const s = await this.stato(), ora = this.adesso();
      if (s && ora - s.toccata < SCADE && s.fase !== "fine") return J({ errore: "occupato" }, 409);
      const { codice } = await req.json();
      this.s = M.nuovaStanza({ codice, ora, formati });
      this.s.tv = casuale();
      [this.s.astaAttiva, this.s.ritmoAttivo, this.s.varietaAttiva, this.s.palcoAttivo] = await Promise.all([
        regolaAccesa(this.env, CHIAVE_ASTA), regolaAccesa(this.env, "funzioni.ritmo_party"),
        regolaAccesa(this.env, "funzioni.varieta_party"), regolaAccesa(this.env, "funzioni.party_palco")
      ]);
      await this.salva();
      return J({ ok: true, codice, tv: this.s.tv });
    });
    const s = await this.stato();
    if (!s) return J({ errore: "Serata non trovata. Controlla il codice." }, 404);
    if (url.pathname === "/ws") {
      if (req.headers.get("upgrade") !== "websocket") return J({ errore: "Serve un WebSocket." }, 426);
      const [cliente, server] = Object.values(new WebSocketPair());
      this.ctx.acceptWebSocket(server);
      server.serializeAttachment({});
      return new Response(null, { status: 101, webSocket: cliente });
    }
    if (url.pathname === "/stato") {
      return this.inFila(async () => {
        const chi = this.riconosci({ ruolo: url.searchParams.get("ruolo"), id: url.searchParams.get("id"), chiave: url.searchParams.get("chiave") });
        if (chi.errore) return J(chi, 403);
        const prima = s.giocatori.map(g => g.online);
        if (chi.id) { const g = s.giocatori.find((x) => x.id === chi.id); if (g) g.visto = this.adesso(); }
        this.presenze();
        // La TV può essere su WebSocket mentre il telefono rientra in HTTP.
        // Avvisiamo il gruppo solo se la disponibilità è davvero cambiata.
        if (riprendiAsta(s, this.adesso())) {
          await this.salva();
          this.trasmetti();
        } else if (s.giocatori.some((g,i) => g.online !== prima[i])) this.trasmetti();
        return J({ stato: this.vistaPer(chi.id) });
      });
    }
    if (url.pathname === "/azione" && req.method === "POST") {
      let b; try { b = await req.json(); } catch { return J({ errore: "Dati non validi." }, 400); }
      const r = await this.inFila(() => this.gestisci(b, null));
      return J(r, r.errore ? 400 : 200);
    }
    return J({ errore: "Non trovato." }, 404);
  }

  riconosci({ ruolo, id, chiave }) {
    const s = this.s;
    if (ruolo === "tv") return chiave && chiave === s.tv ? { tv: true } : { errore: "Chiave della TV non valida." };
    if (ruolo === "tel") {
      const g = s.giocatori.find((x) => x.id === id);
      return g && chiave && g.chiave === chiave ? { id } : { errore: "Non sei in questa serata." };
    }
    return { spettatore: true };
  }

  // b = {ruolo, id, chiave, azione: {t, ...}}; ws = WebSocket di chi scrive (o null se HTTP)
  async gestisci(b, ws) {
    const s = await this.stato();
    if (!s) return { errore: "Serata non trovata." };
    const a = b?.azione || {};
    const ctx = this.ctxMotore();
    let chi;
    if (a.t === "entra") {
      if (s.fase !== "attesa" && !(b.id && s.giocatori.some((g) => g.id === b.id && g.chiave === b.chiave))) return { errore: "La serata è già cominciata: aspetta la prossima." };
      const gia = s.giocatori.find((g) => g.id === b.id && g.chiave === b.chiave);
      const id = gia ? gia.id : "g" + casuale(6), chiave = gia ? gia.chiave : casuale();
      const r = M.entra(s, { id, chiave, nome: a.nome, avatar: a.avatar, ora: ctx.ora });
      if (r.errore) return r;
      chi = { id };
      r.giocatore.visto = ctx.ora;
      if (ws) ws.serializeAttachment({ ruolo: "tel", id });
      this.presenze(); riprendiAsta(s, ctx.ora); await this.salva(); this.trasmetti();
      return { ok: true, id, chiave, stato: this.vistaPer(id) };
    }
    chi = this.riconosci(b);
    if (chi.errore) return chi;
    if (ws) ws.serializeAttachment({ ruolo: chi.tv ? "tv" : chi.id ? "tel" : "spettatore", id: chi.id || null });
    const g = chi.id && s.giocatori.find((x) => x.id === chi.id);
    if (g) g.visto = ctx.ora;
    this.presenze();
    const comanda = chi.tv || g?.capo;
    let r = { ok: true };
    switch (a.t) {
      case "ciao": riprendiAsta(s, ctx.ora); break;
      case "serata":
        if (!comanda || s.fase !== "attesa") return { errore: "Solo il capo sceglie la serata." };
        if (!ctx.formati.serate.some((x) => x.id === a.id)) return { errore: "Serata sconosciuta." };
        s.serata = a.id; break;
      case "opzione":
        if (!comanda || s.fase !== "attesa") return { errore: "Solo il capo cambia le opzioni." };
        if (!(formati.opzioni || []).some((o) => o.id === a.id)) return { errore: "Opzione sconosciuta." };
        s.opzioni[a.id] = !!a.acceso; break;
      case "avvia": case "avanti":
        if (!comanda) return { errore: "Solo il capo può andare avanti." };
        if (s.fase === "attesa" && s.serata === "asta" && s.giocatori.filter(x => !x.uscito && x.online).length < 4)
          return { errore: "Per l’asta servono almeno quattro telefoni collegati." };
        if (s.round?.tipo === "asta" && ["scelta", "gioco", "ultima"].includes(s.fase))
          return { errore: "L’asta segue il tempo sul tabellone." };
        if (s.fase === "attesa") s.momentiAttivi = await regolaAccesa(this.env, "funzioni.momenti_party");
        r = await M.avanti(s, ctx); break;
      case "espelli":
        if (!comanda) return { errore: "Solo il capo." };
        M.esci(s, String(a.id)); break;
      case "esci":
        if (!g) return { errore: "Non sei in questa serata." };
        M.esci(s, g.id); break;
      case "podio":
        if (!comanda || s.fase !== "fine") return { errore: "Solo il capo, a fine serata." };
        s.saltaMomenti = true;
        break;
      case "rivincita":
        if (!comanda || s.fase !== "fine") return { errore: "Solo il capo, a fine serata." };
        M.rivincita(s);
        break;
      case "missione":
        if (!g) return { errore: "Non sei in questa serata." };
        r = segna(s, g.id, a.fatta); break;
      case "risposta": case "voto": case "scelta":
        if (!g) return { errore: "Non sei in questa serata." };
        r = await M.azione(s, g.id, { testo: a.testo, voto: a.voto, scelta: a.scelta }, ctx); break;
      default: return { errore: "Azione sconosciuta." };
    }
    if (r?.errore) { await this.salva(); return r; }
    await this.salva(); this.trasmetti();
    return { ...r, stato: this.vistaPer(chi.id) };
  }

  async webSocketMessage(ws, msg) {
    let b; try { b = JSON.parse(typeof msg === "string" ? msg : new TextDecoder().decode(msg)); } catch { return; }
    if (b?.azione?.t === "ping") { try { ws.send('{"t":"pong"}'); } catch {} return; }
    const r = await this.inFila(() => this.gestisci(b, ws)).catch((e) => ({ errore: String(e?.message || e) }));
    try { ws.send(JSON.stringify({ t: "esito", n: b?.n ?? null, ...r })); } catch { /* chiuso */ }
  }
  async webSocketClose(ws) {
    await this.inFila(async () => {
      if (!(await this.stato())) return;
      const a = ws.deserializeAttachment?.() || {};
      ws.serializeAttachment({});
      if (a.id) { const g = this.s.giocatori.find((x) => x.id === a.id); if (g) g.visto = this.adesso() - PRESENTE; }
      this.presenze(); this.trasmetti();
    });
  }
  async webSocketError(ws) { return this.webSocketClose(ws); }

  async alarm() {
    await this.inFila(async () => {
      const s = await this.stato();
      if (!s) return;
      const ora = this.adesso();
      if (ora - s.toccata >= SCADE - 1000 && (s.scadenza == null || s.fase === "fine")) {
        for (const ws of this.ctx.getWebSockets()) try { ws.close(1000, "serata scaduta"); } catch {}
        await this.ctx.storage.deleteAll(); this.s = null; return;
      }
      this.presenze();
      if (s.scadenza != null && ora >= s.scadenza) {
        await M.scaduto(s, this.ctxMotore());
        await this.salva(); this.trasmetti();
      } else {
        await this.programma(ora);
        if (s.fase === "gioco" && s.round?.tipo === "indovina") this.trasmetti();
      }
    });
  }
}
