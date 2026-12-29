// Le due varianti si scelgono alla creazione. Le stanze senza variante continuano
// con le regole originali, incluse quelle già in corso al cambio di versione.
import { enigmi, internazionale, inLingua, formeIn, rispostaEsatta } from "./percorsi.js";
import { percentualeTorneo, taraturaPrivata } from "./affinita.js";
import { percentualeLingua } from "./motore_lingue.js";
import { percentualeConMira, parolaNuovaMira } from "./affinita_mira.js";
import { compostoNoto, percentualeTesto } from "./composti.js";
import { offensivo } from "./filtro_nick_5a.js";
import temi from "../apps/gioco/assets/dati/temi.json" with { type: "json" };

const SCELTA = 30_000;
const ROUND = 120_000;

// Il caricamento dei dati dei tentativi può cedere il turno ad altre richieste.
// Una sola lettura/modifica/scrittura per codice, senza fermare le altre stanze.
const code = new WeakMap();
export async function inOrdine(utenti, chiave, opera) {
  if (!code.has(utenti)) code.set(utenti, new Map());
  const coda = code.get(utenti);
  const turno = (coda.get(chiave) || Promise.resolve()).catch(() => {}).then(opera);
  coda.set(chiave, turno);
  try { return await turno; }
  finally { if (turno === coda.get(chiave)) coda.delete(chiave); }
}

export async function verificaCreazione(env, modo, variante, ids) {
  const prevista = modo === "2v2" ? "intesa" : "bluff";
  if (variante !== prevista) return [400, "Variante non disponibile per questa stanza."];
  const minimo = variante === "intesa" ? 5 : 3;
  if (new Set(ids).size !== ids.length || ids.some(id => {
    const e = enigmi.get(id);
    return !e || !internazionale(e) || e.indizi.length < minimo;
  })) return [400, "Scegli enigmi diversi del catalogo internazionale."];
  if (!env.ASPETTO) return;
  const chiave = variante === "intesa" ? "funzioni.intesa_2v2" : "funzioni.bluff_battaglia";
  try {
    const r = await env.ASPETTO.get(env.ASPETTO.idFromName("aspetto")).fetch(new Request("https://x/manifesto"));
    if (!r.ok) throw Error();
    const regola = (await r.json()).regole?.[chiave], ora = Date.now();
    if (regola?.valore === false && (!regola.dal || Date.parse(regola.dal) <= ora) &&
        (!regola.al || Date.parse(regola.al) > ora)) return [403, "Variante momentaneamente disattivata."];
  } catch {
    return [503, "Non riesco a verificare la disponibilità. Riprova tra poco."];
  }
}

const conclusa = x => !!(x?.risolta || x?.arreso);
const assente = g => g.uscito || g.assente;
const compagno = (sa, io) => sa.giocatori.find(g => g.id !== io.id && g.squadra === io.squadra);
// una parola del gioco, anche composta: «libero professionista» (29/12/2026)
const singola = p => p.length <= 40 && /^\p{L}+(?:['’ -]\p{L}+)*$/u.test(p);
const giusta = (e, parola, lingua) => rispostaEsatta(formeIn(e, lingua), parola, lingua);

function inBluff(sa, ora) {
  return sa.variante === "bluff" && !sa.finito && sa.round >= 0 && ora >= sa.inizio;
}

// La rivelazione è irreversibile anche se un giocatore si riconnette.
export function aggiornaScelte(sa, ora) {
  if (!inBluff(sa, ora) || sa.scoperto === sa.round) return;
  const m = sa.mosse[sa.round] ??= {};
  for (const g of sa.giocatori) {
    if (g.bot && !m[g.id]) m[g.id] = { scelta: Math.random() < .5 ? "rischia" : "indizio", best: 0 };
  }
  if (ora < sa.inizio + SCELTA && sa.giocatori.some(g =>
    !assente(g) && !conclusa(m[g.id]) && !m[g.id]?.scelta)) return;
  for (const g of sa.giocatori) {
    const x = m[g.id] ??= { best: 0 };
    if (!conclusa(x) && !x.scelta) x.scelta = "indizio";
  }
  sa.scoperto = sa.round;
  sa.rivelazione = Math.min(ora, sa.inizio + SCELTA);
}

function parolaDi(b) {
  if (typeof b.parola !== "string" || b.parola.length > 160) return "";
  return b.parola.trim().normalize("NFC").toLowerCase().replace(/[’`]/g, "'");
}

// La risposta Bluff rimane privata. Si conserva soltanto l'esito, in modo che
// nemmeno una seconda richiesta con la stessa parola possa cambiare la puntata.
function bluff(sa, io, x, b, ora, e) {
  if (sa.scoperto !== sa.round) {
    if (!["rischia", "indizio"].includes(b.azione)) return [409, "Scegli prima se rischiare o chiedere un indizio."];
    if (x.scelta && x.scelta !== b.azione) return [409, "Hai già fatto la tua scelta."];
    x.scelta = b.azione;
    return;
  }
  if (b.azione === x.scelta) return; // ritrasmissione dopo la rivelazione
  if (b.azione !== "finale") return [409, "La scelta è conclusa. Invia la risposta finale."];
  const parola = parolaDi(b);
  if (!parola) return [400, "Scrivi la risposta."];
  x.risolta = giusta(e, parola, io.lingua);
  x.arreso = !x.risolta;
  x.ms = Math.max(0, ora - sa.rivelazione);
  x.best = x.risolta ? 100 : 0;
  if (x.risolta) io.risolte = (io.risolte || 0) + 1;
}

// Stesso calcolo delle partite a punteggio dei tornei. Non usare il record
// dichiarato dal dispositivo per assegnare punti o per validare un passaggio.
async function percentuale(env, e, lingua, parola) {
  const versione = inLingua(e, lingua);
  const l = versione === e ? "it" : lingua;
  const p = await percentualeTesto(env, l, e.id, parola, async (una) => {
    const tentativo = await parolaNuovaMira(env, l, e.id, una) || una;
    const base = versione === e
      ? await percentualeTorneo(env, e.parola, tentativo, { obbligatoria: !!taraturaPrivata(env) })
      : await percentualeLingua(env, l, versione.parola, tentativo);
    return percentualeConMira(env, l, e.id, tentativo, base);
  }, (una) => giusta(e, una, lingua));
  return Number.isFinite(p) ? Math.min(99, Math.max(0, p)) : null;
}

// Solo una parola nota può uscire dalla schermata privata. Un punteggio
// numerico (anche zero) proviene dal vocabolario della lingua. Il motore può
// stimare un composto dai suoi pezzi: con i separatori serve invece una
// corrispondenza intera nel catalogo editoriale o nell'elenco dei composti, mai testo libero.
const cataloghi = new Map();
async function nota(env, parola, p, lingua) {
  if (!singola(parola)) return false;
  if (p !== null && (/^\p{L}+$/u.test(parola) || await compostoNoto(env, lingua, parola))) return true;
  if (!cataloghi.has(lingua)) {
    const parole = new Set();
    for (const e of enigmi.values()) {
      for (const forma of formeIn(e, lingua)) parole.add(forma.toLowerCase().normalize("NFC"));
    }
    cataloghi.set(lingua, parole);
  }
  return cataloghi.get(lingua).has(parola);
}

async function passa(st, sa, io, x, parola, e, vietate) {
  if (x.inviata === parola && parola) return;
  if (x.inviata) return [409, "Hai già passato una parola in questo round."];
  if (!singola(parola) || !x.tentativi?.includes(parola)) return [409, "Scegli una parola che hai già provato."];
  const altro = compagno(sa, io);
  if (!altro || altro.uscito) return [409, "Il compagno ha lasciato la stanza."];
  const blocchi = await st.get(["blk:" + io.id, "blk:" + altro.id]);
  if (blocchi.get("blk:" + io.id)?.includes(altro.id) || blocchi.get("blk:" + altro.id)?.includes(io.id))
    return [403, "Passaggio non disponibile."];
  if (vietate.test(parola) || await offensivo(st, parola, vietate) ||
      giusta(e, parola, altro.lingua || io.lingua)) return [409, "Scegli un'altra parola."];
  x.inviata = parola;
}

export async function mossa(utenti, sa, io, b, ora, vietate) {
  const m = sa.mosse[sa.round] ??= {};
  const x = m[io.id] ??= { best: 0 };
  if (b.arreso === true) { x.arreso = true; return; }
  const e = enigmi.get(sa.enigmi[sa.round]);
  if (!e) return [409, "Enigma non disponibile."];
  if (sa.variante === "bluff") return bluff(sa, io, x, b, ora, e);
  const parola = parolaDi(b);
  if (b.azione === "passa") return passa(utenti.ctx.storage, sa, io, x, parola, e, vietate);
  if (b.azione && b.azione !== "prova") return [400, "Azione non disponibile."];
  if (!parola) return [400, "Scrivi una parola."];
  if (giusta(e, parola, io.lingua)) {
    x.risolta = true;
    x.ms = ora - sa.inizio;
    x.best = 100;
    io.risolte = (io.risolte || 0) + 1;
    return;
  }
  let p;
  try { p = await percentuale(utenti.env, e, io.lingua, parola); }
  catch { return [503, "Il tentativo non è stato registrato. Riprova."]; }
  const altro = compagno(sa, io);
  const condivisibile = await nota(utenti.env, parola, p, io.lingua) && !vietate.test(parola) &&
    !giusta(e, parola, altro?.lingua || io.lingua);
  x.best = Math.max(x.best, p ?? 0);
  x.ultimo = { parola, best: p ?? 0, condivisibile };
  if (condivisibile && !x.tentativi?.includes(parola)) {
    (x.tentativi ??= []).push(parola);
    if (x.tentativi.length > 100) x.tentativi.shift();
  }
}

export function vista(sa, mio, m, ora) {
  if (!sa.variante) return {};
  if (sa.round < 0 || sa.finito) return { variante: sa.variante, ...(sa.ordine ? { ordine: sa.ordine } : {}) };
  const x = m[mio], finito = conclusa(x);
  if (sa.variante === "intesa") {
    const io = sa.giocatori.find(g => g.id === mio);
    const altro = io && compagno(sa, io);
    const primo = sa.giocatori.find(g => g.squadra === io?.squadra) === io;
    return { variante: sa.variante, intesa: {
      indici: primo ? [0, 2, 4] : [1, 3, 4],
      inviata: x?.inviata || null, ricevuta: m[altro?.id]?.inviata || null,
      tentativi: x?.tentativi || [], ultimo: x?.ultimo || null, finito,
    } };
  }
  const finale = sa.scoperto === sa.round;
  const tempo = (finale ? ROUND : SCELTA) - Math.max(0, ora - sa.inizio);
  return { variante: sa.variante, bluff: {
    fase: finale ? "finale" : "scelta",
    secondi: Math.max(0, Math.ceil(tempo / 1000)), scelta: x?.scelta || null,
    dichiarati: finale ? sa.giocatori.filter(g => m[g.id]?.scelta === "rischia").map(g => g.nick) : [],
    finito, risolta: !!x?.risolta,
  } };
}

export function esitoBluff(sa, esito, m) {
  for (const g of sa.giocatori) {
    const x = m[g.id], risolta = !!x?.risolta;
    const scelta = x?.scelta || null;
    const punti = scelta === "rischia" ? (risolta ? 15 : -5) : (risolta ? 10 : 0);
    g.punti += punti;
    if (risolta) g.tempo = (g.tempo || 0) + x.ms;
    esito.righe.push({ nick: g.nick, valore: risolta ? 100 : 0, punti, scelta, risolta });
  }
  esito.righe.sort((a, b) => b.punti - a.punti);
}

export const ordineBluff = (a, b) => b.punti - a.punti ||
  (b.risolte || 0) - (a.risolte || 0) || (a.tempo || 0) - (b.tempo || 0);

export function podio(sa) {
  return [...sa.giocatori].sort((a, b) => Number(!!assente(a)) - Number(!!assente(b)) ||
    ordineBluff(a, b)).map(g => g.nick);
}

// I simulati decidono come gli umani prima della rivelazione. Se gli umani
// hanno già risposto, completano il tentativo senza allungare il round.
export function botBluff(sa, g, x, piano, ora) {
  if (sa.scoperto !== sa.round || conclusa(x)) return;
  const attendi = sa.giocatori.some(y => !y.bot && !assente(y) && !conclusa(sa.mosse[sa.round][y.id]));
  const durata = piano.fine ? Math.max(3, Math.round(piano.fine / 3)) : 25;
  if (attendi && ora - sa.rivelazione < durata * 1000) return;
  x.risolta = !!piano.fine;
  x.arreso = !x.risolta;
  x.ms = durata * 1000;
  x.best = x.risolta ? 100 : 0;
  if (x.risolta) g.risolte = (g.risolte || 0) + 1;
}

// Un compagno simulato prova una parola editoriale dello stesso tema nella
// lingua del destinatario, mai la soluzione o una delle forme accettate.
export function botIntesa(sa, g, x, sec) {
  if (sec < 12 || x.inviata || x.risolta) return;
  const altro = compagno(sa, g);
  if (!altro || altro.bot || assente(altro)) return;
  const e = enigmi.get(sa.enigmi[sa.round]), tema = e && temi[e.parola];
  if (!tema) return;
  for (const esca of enigmi.values()) {
    if (temi[esca.parola] !== tema || !internazionale(esca)) continue;
    const p = inLingua(esca, altro.lingua).parola;
    if (!singola(p) || giusta(e, p, altro.lingua)) continue;
    x.tentativi = [p];
    x.inviata = p;
    return;
  }
}
