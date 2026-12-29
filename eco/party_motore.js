// Allusive Party (19/12/2026): serata tra amici con la TV come tabellone e i telefoni come tastiere.
// Questo file è il MOTORE: regole uguali per tutte le serate, senza rete né archivio (si prova da solo,
// test/party.test.mjs). Le serate, i round, i testi, i tempi e i punti stanno in party/formati.json:
// per inventare una serata nuova basta cambiare quel file (guida: party/LEGGIMI.md).
//
// Un round ha un «tipo», cioè uno dei mattoni qui sotto (TIPI). Ogni mattone ha le sue fasi:
//   presenta → (fasi del tipo: gioco, vota, ultima, scelta…) → svela → classifica → round dopo … → fine
// Il server chiama:  nuovaStanza → entra → azione(...) → scaduto(...) quando finisce il tempo,
// e manda a ognuno vista(stanza, chi): la TV vede il tabellone, il telefono solo ciò che gli serve.

import { estraiTesto, opzioniMomento, ruoloSegreto, segnaMomento } from "./party_varieta.js";
import { assegna, mostraCarte, traditore } from "./party_missioni.js";
import { creaAttivita } from "./party_attivita.js";
import { asta, latoAssente } from "./party_asta.js";
import { momentoRound, finaleParty } from "./party_momenti.js";
import { programmaPerGruppo } from "./party_scalette.js";
import { disegno } from "./party_disegno.js";
import { piana } from "./composti.js";

export const MAX_GIOCATORI = 10;
export const MIN_GIOCATORI = 2;
const MAX_TESTO = 60;

export const pulisci = (x, n = MAX_TESTO) => String(x ?? "").normalize("NFC").replace(/[\u0000-\u001f\u007f<>]/g, "").replace(/\s+/g, " ").trim().slice(0, n);
export const normalizza = (x) => pulisci(x).toLowerCase().replace(/[’`]/g, "'");
const mescola = (a, rnd) => { const b = [...a]; for (let i = b.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [b[i], b[j]] = [b[j], b[i]]; } return b; };
const scegli = (a, rnd) => a[Math.floor(rnd() * a.length)];
const num = (x, d, min, max) => { const n = Number(x); return Number.isFinite(n) ? Math.max(min, Math.min(max, n)) : d; };

// {primo}, {ultimo}, {casuale}, {parola}… nei testi delle serate
export function riempi(testo, valori) {
  return String(testo ?? "").replace(/\{(\w+)\}/g, (t, k) => (valori[k] ?? t));
}

export function nuovaStanza({ codice, ora, formati, lingua = "it" }) {
  return {
    v: 1, codice, creata: ora, toccata: ora, lingua,
    serata: formati.predefinita || formati.serate[0].id,
    opzioni: {}, // interruttori della serata scelti dal capo (es. sfide: false)
    fase: "attesa", indice: -1, scadenza: null, round: null,
    giocatori: [], usati: [], storia: [], n: 0,
  };
}

const presenti = (s) => s.giocatori.filter((g) => !g.uscito);
const online = (s) => presenti(s).filter((g) => g.online !== false);
function scaletta(s, serata) {
  if (!serata.minuti) return serata;
  const n = s.fase !== "attesa" && s.platea ? s.platea : Math.max(2, presenti(s).length);
  return programmaPerGruppo(serata, n, s.opzioni, d => adatta(s, d, n), d => durataRound(s, d, n), s.ritmoAttivo === true);
}
export const definizioneSerata = (s, formati) => scaletta(s, formati.serate.find((x) => x.id === s.serata) || formati.serate[0]);
const defRound = (s, formati) => definizioneSerata(s, formati).round[s.indice];

// L’ordine di ingresso stabilizza il disegno, ma non decide né posti né premi.
export const classifica = (s) => [...presenti(s)].sort((a, b) => b.punti - a.punti || a.ordine - b.ordine);

// Classifica sportiva: 1, 1, 3. Le posizioni sono una fotografia prima
// dell’aggiornamento dei punteggi, necessaria anche per la rimonta.
function posizioni(s) {
  const pos = new Map();
  let posto;
  classifica(s).forEach((g, i, lista) => {
    if (!i || lista[i-1].punti !== g.punti) posto = i + 1;
    pos.set(g.id, posto);
  });
  return pos;
}

function valoriTesto(s, rnd) {
  const c = classifica(s), p = presenti(s);
  return {
    primo: c[0]?.nome ?? "", ultimo: c[c.length - 1]?.nome ?? "", casuale: p.length ? scegli(p, rnd).nome : "",
    secondo: c[1]?.nome ?? "", capo: s.giocatori.find((g) => g.capo)?.nome ?? "",
  };
}

// ---------------------------------------------------------------- giocatori
export function entra(s, { id, chiave, nome, avatar, ora }) {
  const gia = s.giocatori.find((g) => g.id === id);
  if (gia) { gia.online = true; gia.uscito = false; return { ok: true, giocatore: gia }; }
  if (s.fase !== "attesa") return { errore: "La serata è già cominciata: aspetta la prossima." };
  if (presenti(s).length >= MAX_GIOCATORI) return { errore: "La serata è piena (massimo " + MAX_GIOCATORI + ")." };
  let n = pulisci(nome, 16) || "Giocatore";
  const nomi = new Set(presenti(s).map((g) => g.nome.toLowerCase()));
  for (let i = 2; nomi.has(n.toLowerCase()); i++) n = pulisci(nome, 13) + " " + i;
  const av = pulisci(avatar, 40);
  const g = { id, chiave, nome: n, avatar: presenti(s).some((x) => x.avatar === av) ? "" : av, punti: 0, ultimiPunti: 0,
    ordine: s.n++, capo: !presenti(s).some((x) => x.capo), online: true, stat: {}, entrato: ora };
  s.giocatori.push(g);
  return { ok: true, giocatore: g };
}

export function esci(s, id) {
  const g = s.giocatori.find((x) => x.id === id);
  if (!g) return;
  if (s.fase === "attesa") s.giocatori = s.giocatori.filter((x) => x !== g);
  else g.uscito = true;
  if (g.capo) { g.capo = false; const altro = presenti(s).find((x) => x.online !== false) || presenti(s)[0]; if (altro) altro.capo = true; }
}

const stat = (g, k, v = 1) => { g.stat[k] = (g.stat[k] || 0) + v; };
const statMax = (g, k, v, extra) => { if (!(k in g.stat) || v > g.stat[k]) { g.stat[k] = v; if (extra) Object.assign(g.stat, extra); } };

// Il tempo del motore governa sia la vista sia la prossima notifica WebSocket.
function indiziVisibili(r, ora) {
  if (!r.indiziOgni) return r.indizi.length;
  const trascorso = Math.max(0, ora - r.partenza);
  return Math.min(r.indizi.length, 1 + Math.floor(trascorso / (r.indiziOgni * 1000)));
}

export function prossimoAvviso(s, ora) {
  if (s.fase !== "gioco" || s.round?.tipo !== "indovina") return s.scadenza;
  const r = s.round.dati, n = indiziVisibili(r, ora);
  return n < r.indizi.length ? Math.min(s.scadenza, r.partenza + n * r.indiziOgni * 1000) : s.scadenza;
}

// ---------------------------------------------------------------- flusso della serata
// Il reset conserva soltanto la memoria della stanza tra una partita e la successiva.
export function rivincita(s) {
  if (s.squadreAsta) s.rivinciteAsta = (s.rivinciteAsta || 0) + 1;
  s.giocatori = s.giocatori.filter((x) => !x.uscito).map((x) => ({ ...x, punti: 0, ultimiPunti: 0, stat: {} }));
  Object.assign(s, { fase: "attesa", indice: -1, scadenza: null, round: null, storia: [], saltaMomenti: false, squadreAsta: null, missioni: null, traditore: null, iniziata: null, finita: null });
}

export function avvia(s, { formati, ora, rnd, servizi }) {
  if (s.fase !== "attesa") return { errore: "La serata è già cominciata." };
  if (presenti(s).length < MIN_GIOCATORI) return { errore: "Servono almeno " + MIN_GIOCATORI + " giocatori." };
  if (s.serata === "asta" && presenti(s).length >= asta.minGiocatori) {
    const lato = latoAssente(s);
    if (lato) return { errore: "Servono due telefoni collegati per squadra. Controlla " + lato + "." };
  }
  s.iniziata = ora;
  s.platea = presenti(s).length;
  if (s.opzioni.missioni !== false && formati.missioni?.length >= presenti(s).length) {
    assegna(s, mescola(formati.missioni, rnd), rnd, definizioneSerata(s, formati).round.some(r => r.tipo === "traditore"));
  }
  return prossimoRound(s, { formati, ora, rnd, servizi });
}

// Le tre pause usano un'unica scadenza per tutti. Un tempo esplicito
// dell'autore ha sempre precedenza. Non accorciare scrittura, voto o asta.
const dinamico = (s,d) => s.ritmoAttivo === true && d.tipo !== "asta";
function presentazione(s,d,testo) {
  const lettura = Math.max(4, Math.min(15, 2 + Math.ceil((testo || "").length / 17)));
  return num(d.presentaSecondi, dinamico(s,d) ? lettura : 8, 0, 60);
}
function rivelazione(d, n, dati) {
  const scritti = dati && Object.values(dati.risposte || {}).join(" ").length;
  switch (d.tipo) {
    case "indovina": return Math.min(12, 5 + Math.ceil(n / 2));
    case "telepatia": return Math.min(13, 6 + Math.ceil(n / 2));
    case "scrivi_vota": return Math.min(24, 7 + Math.ceil((scritti ?? n * 24) / 22));
    case "momento": return 6;
    case "impostore": return Math.min(16, 8 + Math.ceil(n / 2));
    case "mimo": case "disegno": return 9;
    case "storia": case "processo": case "traditore": return 16;
    default: return 10;
  }
}
function pausaClassifica(n, cambi, vetta) {
  return Math.min(12, (vetta ? 8 : cambi ? 6 : 3) + Math.ceil(n / 4));
}

async function prossimoRound(s, ctx) {
  const serata = definizioneSerata(s, ctx.formati);
  for (s.indice++; s.indice < serata.round.length; s.indice++) {
    const d = serata.round[s.indice];
    if (!inScaletta(s, d, presenti(s).length)) continue;
    s.round = { tipo: d.tipo, titolo: riempi(d.titolo, valoriTesto(s, ctx.rnd)), testo: riempi(d.testo, valoriTesto(s, ctx.rnd)), dati: {}, punti: {} };
    const secondi = presentazione(s, d, s.round.testo);
    if (secondi > 0) { s.fase = "presenta"; s.scadenza = ctx.ora + secondi * 1000; return { ok: true }; }
    return iniziaTipo(s, ctx);
  }
  s.fase = "fine"; s.scadenza = null; s.round = null; s.finita = ctx.ora;
  return { ok: true };
}

async function iniziaTipo(s, ctx) {
  const d = defRound(s, ctx.formati);
  // Una disconnessione può avvenire durante la presentazione.
  if (!ruoloGiocabile(s,d)) return prossimoRound(s, ctx);
  try {
    await TIPI[d.tipo].inizia(s, d, ctx);
  } catch (e) {
    // un round che non riesce a partire (es. niente enigmi) non blocca la serata: si passa al prossimo
    s.round.errore = String(e?.message || e);
    return prossimoRound(s, ctx);
  }
  return { ok: true };
}

function chiudiRound(s, ctx) {
  const d = defRound(s, ctx.formati);
  const prima = posizioni(s);
  const molt = num(d.moltiplicatore, 1, 0, 10);
  if (s.round.tipo === "asta" && s.round.dati.vince != null) {
    const squadra = s.squadreAsta[s.round.dati.vince];
    squadra.punti += Math.round(s.round.punti[squadra.membri[0]] * molt);
  }
  for (const g of presenti(s)) {
    const p = Math.round((s.round.punti[g.id] || 0) * molt);
    g.ultimiPunti = p; g.punti += p;
  }
  const dopo = posizioni(s);
  if (dinamico(s,d)) {
    const cambi = {};
    let vetta = false;
    for (const [id, posto] of dopo) {
      const salto = prima.get(id) - posto;
      if (salto > 0) cambi[id] = salto;
      if (posto === 1 && salto > 0) vetta = true;
    }
    const variata = [...dopo].some(([id, posto]) => prima.get(id) !== posto);
    s.round.risultati = { cambi, attesa: pausaClassifica(dopo.size, variata, vetta) };
  }
  for (const g of presenti(s)) {
    const recupero = prima.get(g.id) - dopo.get(g.id);
    if (recupero > 0) statMax(g, "rimonta", recupero);
  }
  // Lo storico conserva i punti assegnati sul tabellone, inclusi i
  // moltiplicatori e gli arrotondamenti. I valori base restano nel round.
  const punti = Object.fromEntries(presenti(s).map(g => [g.id, g.ultimiPunti]));
  const voce = { tipo: s.round.tipo, titolo: s.round.titolo, punti };
  if (s.momentiAttivi && !s.squadreAsta) {
    const momento = momentoRound(s.round, presenti(s), prima, dopo);
    if (momento) voce.momento = momento;
  }
  s.storia.push(voce);
  s.fase = "svela";
  s.scadenza = ctx.ora + num(d.svelaSecondi, dinamico(s,d) ? rivelazione(d, dopo.size, s.round.dati) : 14, 3, 120) * 1000;
}

// «avanti» del capo o della TV: salta l'attesa della fase in corso
export async function avanti(s, ctx) {
  if (s.fase === "attesa") return avvia(s, ctx);
  if (s.fase === "fine") return { ok: true };
  return scaduto(s, ctx, true);
}

// tempo finito (o «avanti»): chiude la fase in corso e prepara la prossima
export async function scaduto(s, ctx, forzato = false) {
  if (!forzato && (s.scadenza == null || ctx.ora < s.scadenza)) return { ok: true };
  if (s.fase === "presenta") return iniziaTipo(s, ctx);
  if (s.fase === "svela") {
    const d = defRound(s, ctx.formati);
    if (d.classifica === false) return prossimoRound(s, ctx);
    s.fase = "classifica"; s.scadenza = ctx.ora + num(d.classificaSecondi, s.round.risultati?.attesa ?? 10, 3, 120) * 1000;
    return { ok: true };
  }
  if (s.fase === "classifica") return prossimoRound(s, ctx);
  const d = defRound(s, ctx.formati);
  const fine = await TIPI[s.round.tipo].fineFase(s, d, ctx);
  if (fine) chiudiRound(s, ctx);
  return { ok: true };
}

// risposta, voto o scelta dal telefono
export async function azione(s, id, a, ctx) {
  const g = s.giocatori.find((x) => x.id === id && !x.uscito);
  if (!g) return { errore: "Non sei in questa serata." };
  if (!s.round || !TIPI[s.round.tipo]) return { errore: "Adesso non si gioca." };
  // Il timer del server può svegliarsi dopo lo zero. La risposta non può
  // cambiare il punteggio né essere interpretata come mossa della fase seguente.
  if (s.scadenza != null && ctx.ora >= s.scadenza) return { errore: "Turno concluso. Guarda la TV." };
  const d = defRound(s, ctx.formati);
  const r = await TIPI[s.round.tipo].azione(s, d, g, a, ctx);
  if (r?.errore) return r;
  // tutti hanno fatto: non si aspetta il tempo
  if (r?.fatto || TIPI[s.round.tipo].tuttiPronti?.(s, d)) {
    const fine = await TIPI[s.round.tipo].fineFase(s, d, ctx);
    if (fine) chiudiRound(s, ctx);
  }
  return r || { ok: true };
}

// ---------------------------------------------------------------- mattoni (tipi di round)
const pronti = (s, campo) => online(s).every((g) => s.round.dati[campo]?.[g.id] != null);

// Confronta parole intere, comprese le risposte composte. La punteggiatura
// separa le parole, i segni invisibili no. «Luna!» è uno spoiler, «lunatico» no.
function contieneSoluzione(r, testo) {
  const chiave = x => normalizza(x).normalize("NFKD")
    .replace(/[\p{M}\p{Cf}]/gu, "").replace(/[^\p{L}\p{N}]+/gu, " ").trim();
  const frase = " " + chiave(testo) + " ";
  return [r.parola, ...r.forme].some(f => {
    const forma = chiave(f);
    return forma && frase.includes(" " + forma + " ");
  });
}

export const TIPI = {
  ...creaAttivita({ normalizza, pulisci }),
  asta,
  disegno,
  traditore,
  // Indovina la parola segreta dagli indizi. Sulla TV si vede solo quanto ognuno è vicino.
  indovina: {
    async inizia(s, d, { ora, rnd, servizi }) {
      const e = await servizi.enigma({ usati: s.usati, lingua: s.lingua, difficolta: d.difficolta, rnd });
      if (!e) throw Error("Nessun enigma disponibile.");
      s.usati.push(e.id);
      const quanti = num(d.indizi, 3, 1, e.indizi.length);
      Object.assign(s.round.dati, { enigma: e.id, parola: e.parola, indizi: e.indizi.slice(0, quanti), migliori: {}, tentativi: {}, trovate: [] ,
        limite: d.maxTentativi == null ? null : num(d.maxTentativi, 60, 1, 500),
        indiziOgni: num(d.indiziOgni, 0, 0, 120), partenza: ora });
      s.fase = "gioco"; s.scadenza = ora + num(d.secondi, 90, 10, 600) * 1000;
    },
    async azione(s, d, g, a, { servizi, ora }) {
      const r = s.round.dati;
      if (s.fase !== "gioco") return { errore: "Il round è chiuso." };
      if (r.trovate.includes(g.id)) return { errore: "L'hai già trovata!" };
      const parola = normalizza(a.testo);
      if (!parola) return { errore: "Scrivi una parola." };
      const miei = (r.tentativi[g.id] ||= []);
      if (miei.length >= num(d.maxTentativi, 60, 1, 500)) return { errore: "Hai finito i tentativi." };
      if (miei.some((t) => t.parola === parola)) return { errore: "L'hai già provata." };
      const v = await servizi.valuta({ enigma: r.enigma, parola, lingua: s.lingua });
      if (v == null || v.pct == null) return { errore: "Non conosco «" + parola + "»: prova un'altra parola.", sconosciuta: true };
      const pct = v.esatta ? 100 : Math.min(99.99, Math.max(0, v.pct));
      miei.push({ parola, pct });
      stat(g, "tentativi");
      if (!r.migliori[g.id] || pct > r.migliori[g.id].pct) r.migliori[g.id] = { parola, pct };
      statMax(g, "migliorePct", pct, { miglioreParola: parola });
      if (v.esatta) { r.trovate.push(g.id); stat(g, "trovate"); g.stat.tempoTrovata = Math.min(g.stat.tempoTrovata ?? 1e9, ora - r.partenza); }
      return { ok: true, pct, esatta: !!v.esatta };
    },
    tuttiPronti: (s, d) => online(s).every((g) => s.round.dati.trovate.includes(g.id)
      || (s.round.dati.tentativi[g.id]?.length ?? 0) >= num(d.maxTentativi, 60, 1, 500)),
    async fineFase(s, d) {
      const r = s.round.dati, P = { trovata: 100, primo: 50, fattore: 1, ...(d.punti || {}) };
      for (const g of presenti(s)) {
        const pos = r.trovate.indexOf(g.id);
        s.round.punti[g.id] = pos >= 0 ? P.trovata + (pos === 0 ? P.primo : 0) : Math.round((r.migliori[g.id]?.pct || 0) * P.fattore);
      }
      return true;
    },
    vista(s, chi, tv, ora = Date.now()) {
      const r = s.round.dati;
      const svelato = s.fase !== "gioco";
      const visibili = indiziVisibili(r, ora);
      const out = {
        indizi: tv || svelato ? r.indizi.slice(0, svelato ? r.indizi.length : visibili) : null,
        vicinanza: presenti(s).map((g) => ({ id: g.id, pct: r.migliori[g.id]?.pct ?? null, trovata: r.trovate.includes(g.id), tentativi: (r.tentativi[g.id] || []).length,
          ...(svelato ? { parola: r.migliori[g.id]?.parola ?? null } : {}) })),
        ...(svelato ? { soluzione: r.parola } : {}),
      };
      if (chi) {
        const miei = r.tentativi[chi.id] || [];
        out.miei = miei.slice(-8).reverse();
        out.trovata = r.trovate.includes(chi.id);
        if (r.limite != null) out.tentativiRimasti = Math.max(0, r.limite - miei.length);
      }
      return out;
    },
  },

  // Ognuno scrive di nascosto la prima parola su un tema: più le parole sono vicine, più punti.
  telepatia: {
    async inizia(s, d, { ora, rnd, formati }) {
      const temi = (d.temi?.length ? d.temi : formati.temi) || [];
      if (!temi.length) throw Error("Nessun tema.");
      s.round.dati = { tema: riempi(estraiTesto(s, temi, rnd), valoriTesto(s, rnd)), parole: {}, vicinanze: null };
      s.fase = "gioco"; s.scadenza = ora + num(d.secondi, 40, 10, 300) * 1000;
    },
    async azione(s, d, g, a) {
      if (s.fase !== "gioco") return { errore: "Il round è chiuso." };
      const p = normalizza(a.testo);
      if (!p) return { errore: "Scrivi una parola." };
      s.round.dati.parole[g.id] = p;
      return { ok: true };
    },
    tuttiPronti: (s) => pronti(s, "parole"),
    async fineFase(s, d, { servizi }) {
      const r = s.round.dati, P = { uguale: 100, fattore: 1, ...(d.punti || {}) };
      const chi = presenti(s).filter((g) => r.parole[g.id]);
      const coppie = [];
      for (let i = 0; i < chi.length; i++) for (let j = i + 1; j < chi.length; j++) {
        const a = r.parole[chi[i].id], b = r.parole[chi[j].id];
        const pct = a === b ? 100 : ((await servizi.vicinanza({ a, b, lingua: s.lingua })) ?? 0);
        if (a === b) {
          stat(chi[i], "gemella");
          stat(chi[j], "gemella");
        }
        coppie.push({ a: chi[i].id, b: chi[j].id, pct });
      }
      r.coppie = coppie;
      for (const g of chi) {
        const mie = coppie.filter((c) => c.a === g.id || c.b === g.id);
        const media = mie.length ? mie.reduce((t, c) => t + (c.pct >= 100 ? P.uguale : c.pct * P.fattore), 0) / mie.length : 0;
        s.round.punti[g.id] = Math.round(media);
        stat(g, "telepatia", Math.round(media));
      }
      return true;
    },
    vista(s, chi) {
      const r = s.round.dati, svelato = s.fase !== "gioco";
      return {
        tema: r.tema,
        scritto: presenti(s).map((g) => ({ id: g.id, fatto: r.parole[g.id] != null, ...(svelato ? { parola: r.parole[g.id] ?? null } : {}) })),
        ...(svelato ? { coppie: r.coppie } : {}),
        ...(chi ? { mia: r.parole[chi.id] ?? null } : {}),
      };
    },
  },

  // Tutti conoscono la parola tranne uno. Ognuno scrive un'associazione, poi si vota chi finge.
  impostore: {
    minGiocatori: 3,
    async inizia(s, d, { ora, rnd, servizi }) {
      const e = await servizi.enigma({ usati: s.usati, lingua: s.lingua, difficolta: d.difficolta ?? "facile", rnd });
      if (!e) throw Error("Nessun enigma disponibile.");
      s.usati.push(e.id);
      const imp = ruoloSegreto(s, online(s).length ? online(s) : presenti(s), "impostore", rnd);
      if (!imp) throw Error("Nessun telefono collegato.");
      s.round.dati = { parola: e.parola, forme: e.forme || [e.parola], impostore: imp.id, associazioni: {}, voti: {}, ultima: null };
      s.fase = "gioco"; s.scadenza = ora + num(d.secondi, 45, 10, 300) * 1000;
    },
    async azione(s, d, g, a, { ora }) {
      const r = s.round.dati;
      if (s.fase === "gioco") {
        const p = pulisci(a.testo, 30);
        if (!p) return { errore: "Scrivi un'associazione." };
        // Solo chi conosce la soluzione può ricevere la correzione.
        // L'impostore non deve poter verificare ipotesi prima del voto.
        if (g.id !== r.impostore && contieneSoluzione(r, p))
          return { errore: "La risposta contiene la parola segreta. Prova un’altra associazione." };
        r.associazioni[g.id] = p;
        return { ok: true };
      }
      if (s.fase === "vota") {
        if (a.voto === g.id || !presenti(s).some((x) => x.id === a.voto)) return { errore: "Voto non valido." };
        r.voti[g.id] = a.voto;
        return { ok: true };
      }
      if (s.fase === "ultima") {
        if (g.id !== r.impostore || r.ultima) return { errore: "Tocca all'impostore." };
        const p = normalizza(a.testo);
        if (!p) return { errore: "Scrivi la parola." };
        r.ultima = { parola: p, giusta: r.forme.some((f) => normalizza(f) === p || piana(f) === piana(p)) };
        return { ok: true, fatto: true };
      }
      return { errore: "Il round è chiuso." };
    },
    tuttiPronti(s) {
      if (s.fase === "gioco") return pronti(s, "associazioni");
      if (s.fase === "vota") return pronti(s, "voti");
      return false;
    },
    async fineFase(s, d, { ora }) {
      const r = s.round.dati, P = { scoperto: 50, franca: 150, indovinata: 100, ...(d.punti || {}) };
      if (s.fase === "gioco") {
        // Solo quando le modifiche sono chiuse, oscura le rivelazioni.
        // Vale anche per risposte già accettate da una versione precedente.
        for (const [id, testo] of Object.entries(r.associazioni)) {
          if (contieneSoluzione(r, testo)) delete r.associazioni[id];
        }
        r.associazioniVerificate = true;
        s.fase = "vota"; s.scadenza = ora + num(d.secondiVoto, 30, 10, 300) * 1000;
        return false;
      }
      if (s.fase === "vota") {
        const conta = {};
        for (const v of Object.values(r.voti)) conta[v] = (conta[v] || 0) + 1;
        const max = Math.max(0, ...Object.values(conta));
        const piuVotati = Object.keys(conta).filter((k) => conta[k] === max);
        r.preso = max > 0 && piuVotati.length === 1 && piuVotati[0] === r.impostore;
        r.conta = conta;
        for (const [chi, v] of Object.entries(r.voti)) if (v === r.impostore && chi !== r.impostore) s.round.punti[chi] = (s.round.punti[chi] || 0) + P.scoperto;
        if (!r.preso) {
          // Il silenzio della sala non è un bluff. Occorrono un indizio
          // ammesso e il voto di almeno una persona diversa dall’impostore.
          const gruppo = presenti(s), imp = gruppo.find(g => g.id === r.impostore);
          const votanti = gruppo.some(g => g !== imp && gruppo.some(x => x.id === r.voti[g.id]));
          if (!imp || !r.associazioni[r.impostore] || !votanti) {
            r.senzaVerdetto = true;
            return true;
          }
          s.round.punti[r.impostore] = P.franca;
          stat(imp, "fatteFranche");
          return true;
        }
        s.fase = "ultima"; s.scadenza = ora + num(d.secondiUltima, 25, 5, 120) * 1000;
        return false;
      }
      if (s.fase === "ultima") {
        if (r.ultima?.giusta) s.round.punti[r.impostore] = (s.round.punti[r.impostore] || 0) + P.indovinata;
        return true;
      }
      return true;
    },
    vista(s, chi) {
      const r = s.round.dati, svelato = s.fase === "svela" || s.fase === "classifica";
      // Una stanza ripristinata potrebbe essere già al voto al momento
      // dell'aggiornamento. Proteggere anche il rientro e la vista privata.
      const visibile = id => {
        const testo = r.associazioni[id] ?? null;
        if (testo && s.fase !== "gioco" && !r.associazioniVerificate && contieneSoluzione(r, testo)) return null;
        return testo;
      };
      const out = {
        associazioni: s.fase === "gioco"
          ? presenti(s).map((g) => ({ id: g.id, fatto: r.associazioni[g.id] != null }))
          : presenti(s).map((g) => ({ id: g.id, testo: visibile(g.id) })),
        votato: presenti(s).map((g) => ({ id: g.id, fatto: r.voti[g.id] != null })),
      };
      if (s.fase === "ultima") out.impostore = r.impostore;
      if (svelato) Object.assign(out, { impostore: r.impostore, parola: r.parola, preso: r.preso, senzaVerdetto: !!r.senzaVerdetto, conta: r.conta || {}, ultima: r.ultima });
      if (chi) {
        out.ruolo = chi.id === r.impostore ? "impostore" : "sa";
        if (chi.id !== r.impostore) out.parola = r.parola;
        out.mia = visibile(chi.id); out.mioVoto = r.voti[chi.id] ?? null;
      }
      return out;
    },
  },

  // Uno spunto (es. «Inventa il titolo di un film su {parola}»): ognuno scrive, poi si vota la risposta migliore.
  scrivi_vota: {
    async inizia(s, d, { ora, rnd, servizi, formati }) {
      const spunti = d.spunti?.length ? d.spunti : formati.spunti || [];
      if (!spunti.length) throw Error("Nessuno spunto.");
      let spunto = estraiTesto(s, spunti, rnd);
      if (spunto.includes("{parola}")) {
        const e = await servizi.enigma({ usati: s.usati, lingua: s.lingua, difficolta: "facile", rnd });
        if (e) s.usati.push(e.id);
        spunto = spunto.replaceAll("{parola}", () => e?.parola || "Luna");
      }
      s.round.dati = { spunto: riempi(spunto, valoriTesto(s, rnd)), risposte: {}, voti: {}, ordine: [] };
      s.fase = "gioco"; s.scadenza = ora + num(d.secondi, 60, 10, 300) * 1000;
    },
    async azione(s, d, g, a) {
      const r = s.round.dati;
      if (s.fase === "gioco") {
        const p = pulisci(a.testo, num(d.lunghezza, 60, 10, 120));
        if (!p) return { errore: "Scrivi qualcosa." };
        r.risposte[g.id] = p; return { ok: true };
      }
      if (s.fase === "vota") {
        if (a.voto === g.id) return { errore: "Non puoi votare te stesso." };
        if (!r.risposte[a.voto]) return { errore: "Voto non valido." };
        r.voti[g.id] = a.voto; return { ok: true };
      }
      return { errore: "Il round è chiuso." };
    },
    tuttiPronti(s) {
      if (s.fase === "gioco") return pronti(s, "risposte");
      // vota solo chi può votare qualcun altro
      if (s.fase === "vota") return online(s).every((g) => s.round.dati.voti[g.id] != null || !Object.keys(s.round.dati.risposte).some((k) => k !== g.id));
      return false;
    },
    async fineFase(s, d, { ora, rnd }) {
      const r = s.round.dati, P = { voto: 50, ...(d.punti || {}) };
      if (s.fase === "gioco") {
        r.ordine = mescola(Object.keys(r.risposte), rnd);
        if (r.ordine.length < 2) return true;
        s.fase = "vota"; s.scadenza = ora + num(d.secondiVoto, 30, 10, 300) * 1000; return false;
      }
      const conta = {};
      for (const v of Object.values(r.voti)) conta[v] = (conta[v] || 0) + 1;
      r.conta = conta;
      for (const [id, n] of Object.entries(conta)) {
        s.round.punti[id] = n * P.voto;
        const g = s.giocatori.find((x) => x.id === id); if (g) stat(g, "votiRicevuti", n);
      }
      return true;
    },
    vista(s, chi) {
      const r = s.round.dati, svelato = s.fase === "svela" || s.fase === "classifica";
      const out = { spunto: r.spunto, scritto: presenti(s).map((g) => ({ id: g.id, fatto: r.risposte[g.id] != null, votato: r.voti[g.id] != null })) };
      // in voto le risposte sono anonime (si vede chi l'ha scritta solo allo svelamento)
      if (s.fase === "vota") out.risposte = r.ordine.map((id) => ({ id, testo: r.risposte[id] }));
      if (svelato) out.risposte = Object.keys(r.risposte).map((id) => ({ id, testo: r.risposte[id], voti: r.conta?.[id] || 0 })).sort((a, b) => b.voti - a.voti);
      if (chi) { out.mia = r.risposte[chi.id] ?? null; out.mioVoto = r.voti[chi.id] ?? null; }
      return out;
    },
  },

  // Un momento senza punti: una sfida, una domanda, un brindisi. Se c'è «sceglie», quel giocatore sceglie dal telefono.
  momento: {
    async inizia(s, d, { ora, rnd, formati }) {
      const lista = d.testi?.length ? d.testi : (formati.momenti?.[d.lista] || []);
      if (!lista.length) throw Error("Nessun momento.");
      const val = valoriTesto(s, rnd);
      const cls = classifica(s);
      const scelto = d.sceglie === "primo" ? cls[0] : d.sceglie === "ultimo" ? cls[cls.length - 1] : d.sceglie === "capo" ? s.giocatori.find((g) => g.capo)
        : d.sceglie === "casuale" ? scegli(presenti(s), rnd) : null;
      const carte = opzioniMomento(s, mescola(lista, rnd), scelto ? num(d.opzioni, 3, 1, 6) : 1);
      const opzioni = carte.map((t) => riempi(t, val));
      s.round.dati = { sceglie: scelto?.id ?? null, opzioni, scelta: scelto ? null : 0, carte };
      if (!scelto) { s.round.dati.opzioni = opzioni.slice(0, 1); s.fase = "gioco"; s.scadenza = ora + num(d.secondi, 20, 3, 300) * 1000; return; }
      s.fase = "scelta"; s.scadenza = ora + num(d.secondi, 25, 5, 300) * 1000;
    },
    async azione(s, d, g, a) {
      const r = s.round.dati;
      if (s.fase !== "scelta" || g.id !== r.sceglie) return { errore: "Non tocca a te scegliere." };
      const i = Math.floor(Number(a.scelta));
      if (!(i >= 0 && i < r.opzioni.length)) return { errore: "Scelta non valida." };
      r.scelta = i; return { ok: true, fatto: true };
    },
    async fineFase(s) { s.round.dati.scelta ??= 0; segnaMomento(s); return true; },
    vista(s) {
      const r = s.round.dati;
      return { sceglie: r.sceglie, opzioni: r.opzioni, scelta: r.scelta };
    },
  },
};

// Anche in caso di parità ciascun telefono riceve il proprio testo e la propria parola.
export function titoli(s, formati) {
  const out = [];
  const gruppo = presenti(s);
  function assegnaTitolo(stat, nome, testo) {
    const record = Math.max(0, ...gruppo.map(g => g.stat[stat] || 0));
    if (!record) return;
    const vincitori = gruppo.filter(g => g.stat[stat] === record);
    for (const g of vincitori) {
      const valori = { valore: Math.round(record), parola: g.stat.miglioreParola ?? "", nome: g.nome };
      out.push({ nome, id: g.id, testo: riempi(testo, valori), pari: vincitori.length > 1 });
    }
  }
  for (const t of formati.titoli || []) assegnaTitolo(t.stat, t.nome, t.testo);
  for (const [stat, nome, frase] of [
    ["rimonta", "La rimonta impossibile", "posizioni recuperate in un round"],
    ["gemella", "Mente gemella", "coincidenze perfette"],
    ["risate", "Risata contagiosa", "risate strappate alla sala"],
    ["scene", "Stella del palco", "scene da protagonista"],
  ]) assegnaTitolo(stat, nome, "{nome} · " + frase + " {valore}");
  return out;
}

function ruoloGiocabile(s,d) {
  if (!s.varietaAttiva || s.fase === "attesa" && !s.iniziata) return true;
  if (d.tipo === "impostore") return online(s).length >= 3;
  if (d.tipo === "traditore") return online(s).length >= 3 && !!s.traditore;
  return true;
}

// Regole fisse della prova: non dipendono da chi è collegato in questo momento.
function adatta(s, d, n) {
  return TIPI[d.tipo] && (!d.opzione || s.opzioni[d.opzione] !== false)
    && n >= (d.minGiocatori || TIPI[d.tipo].minGiocatori || 0);
}

const inScaletta = (s, d, n) => adatta(s, d, n) && ruoloGiocabile(s, d);

// Stima dei timer. Le risposte anticipate, il comando Avanti e la prova
// facoltativa dell’impostore possono accorciare o prolungare la partita.
function durataSerata(s, serata, n, attivi) {
  // L'asta ha un numero variabile di rilanci e una durata editoriale dedicata.
  if (serata.id === "asta") return serata.durata;
  let secondi = 0;
  for (const d of serata.round) if (inScaletta(s, d, n)) secondi += durataRound(s, d, n, attivi);
  const minuti = Math.max(1, Math.round(secondi / 60));
  return minuti === 1 ? "circa 1 minuto" : "circa " + minuti + " minuti";
}

function durataRound(s, d, n, attivi = n) {
  const adatta = dinamico(s, d);
  let secondi = presentazione(s, d, d.testo) + num(d.svelaSecondi, adatta ? rivelazione(d, n) : 14, 3, 120);
  if (d.classifica !== false) secondi += num(d.classificaSecondi, adatta ? pausaClassifica(n, true, false) : 10, 3, 120);
  switch (d.tipo) {
    case "indovina": secondi += num(d.secondi, 90, 10, 600); break;
    case "telepatia": secondi += num(d.secondi, 40, 10, 300); break;
    case "scrivi_vota":
    case "impostore":
      secondi += num(d.secondi, d.tipo === "scrivi_vota" ? 60 : 45, 10, 300)
        + num(d.secondiVoto, 30, 10, 300);
      break;
    case "momento": secondi += d.sceglie ? num(d.secondi, 25, 5, 300) : num(d.secondi, 20, 3, 300); break;
    case "disegno": secondi += num(d.secondi, 70, 20, 180); break;
    default:
      secondi += num(d.secondi, 30, 5, 300) * (d.tipo === "storia" ? attivi : 1);
      if (d.tipo === "processo") secondi += num(d.secondiVoto, 20, 5, 300);
  }
  return secondi;
}

// Quello che vede ognuno. chi = giocatore (telefono) o null (TV).
export function vista(s, chi, formati, ora) {
  const serata = definizioneSerata(s, formati);
  const d = s.indice >= 0 ? serata.round[s.indice] : null;
  const numero = Math.max(MIN_GIOCATORI, presenti(s).length);
  const attivi = Math.max(MIN_GIOCATORI, online(s).length);
  const previsti = serata.round.filter((r,i) => i <= s.indice || inScaletta(s, r, numero));
  const posti = posizioni(s);
  const giocati = s.storia.length + (d && !["classifica","svela"].includes(s.fase) ? 1 : 0);
  const giocatori = s.giocatori.filter((g) => !g.uscito).map((g) => ({ id: g.id, nome: g.nome, avatar: g.avatar, punti: g.punti, posto: posti.get(g.id), ultimiPunti: g.ultimiPunti, capo: !!g.capo, online: g.online !== false }));
  const out = {
    codice: s.codice, fase: s.fase, ora, scadenza: s.scadenza, palcoAttivo: s.palcoAttivo !== false,
    serata: { id: serata.id, nome: serata.nome, durata: durataSerata(s, serata, numero, attivi), round: previsti.map((r) => r.titolo) },
    serate: s.fase === "attesa" ? formati.serate.map((x) => ({ id: x.id, nome: x.nome, descrizione: x.descrizione, durata: durataSerata(s, scaletta(s, x), numero, attivi), minimo: x.minimo })) : undefined,
    opzioni: s.fase === "attesa" ? (formati.opzioni || []).map((o) => ({ ...o, acceso: s.opzioni[o.id] !== false })) : undefined,
    indice: s.indice, numeroRound: giocati, totale: giocati + previsti.length - Math.min(s.indice + 1, serata.round.length), giocatori,
    round: s.round ? { tipo: s.round.tipo, titolo: s.round.titolo, testo: s.round.testo, aspetto: d?.aspetto || s.round.tipo, ...(s.fase === "presenta" ? {} : TIPI[s.round.tipo].vista(s, chi, !chi, ora)) } : null,
  };
  if (s.fase === "classifica" && s.round?.risultati) {
    out.risalite = s.round.risultati.cambi;
    // L'indice della scaletta include anche le prove saltate in precedenza.
    const titolo = previsti[s.indice + 1]?.titolo;
    if (titolo && !titolo.includes("{")) out.prossimoTitolo = titolo;
  }
  if (s.fase === "fine") out.titoli = titoli(s, formati), out.durataMinuti = Math.max(1, Math.round(((s.finita || ora) - (s.iniziata || ora)) / 60000));
  const finale = finaleParty(s, giocatori, ora);
  if (finale) out.finale = finale;
  if (chi) out.io = { id: chi.id, nome: chi.nome, capo: !!chi.capo, punti: chi.punti };
  if (s.squadreAsta) out.squadreAsta = s.squadreAsta;
  mostraCarte(s, chi, out);
  return out;
}
