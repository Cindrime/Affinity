import {bonusOrario} from './bonus_orario_5a.js';
import { prezzoSpesa, regolaVoce } from "./listino.js";
import {calendario, orariLocali} from "./fasce_tornei.js";
import {messaggiFasce} from './stati_fasce.js';

import {salvaRegole} from './registro_regole.js';
import { conta, piazzamento } from "./badge_6a.js";
// Lato Utenti (account): saldo del server, espansioni comprate e tornei online.
// cx = { st, ora, token, uid, nick, rac(percorso, corpo?) }  — rac parla con la Raccolta con la chiave interna.
import { enigmi as catalogo, rispostaEsatta, inLingua, linguaValida } from "./percorsi.js";
import { baseDi, copre } from "./lingue_enigma.js";
// Tornei in più lingue (7/12/2026): ogni giocatore vede indizi e soluzione nella sua lingua e risponde in quella.
const lgDi = (t, uid) => (t.lingue && t.lingue[uid]) || "it";
const segnaLingua = (t, uid, lingua) => { if (lingua) t.lingue = { ...(t.lingue || {}), [uid]: linguaValida(lingua) }; };
// A torneo iniziato si può cambiare lingua solo se tutti i suoi enigmi ci sono anche in quella nuova.
const cambiaLingua = (t, uid, lingua) => {
  if (!lingua) return lgDi(t, uid);
  const l = linguaValida(lingua);
  return t.stato === "iscrizioni" || !t.lingue?.[uid] || [...t.enigmi, ...t.enigmiRiserva].every((e) => copre(e, [l])) ? l : lgDi(t, uid);
};
// Le lingue che gli enigmi del torneo devono avere: quelle degli iscritti, più l'italiano se possono entrare i rivali
// simulati (ragionano in italiano).
const lingueTorneo = (t) => [...new Set([...t.iscritti.filter((g) => !g.rivale).map((g) => lgDi(t, g.id)), ...(t.rivaliAmmessi ? ["it"] : [])])];
const chiediLingue = (...l) => "&lingue=" + [...new Set(l.map(linguaValida))].join(",");
import { percentualeTorneo, taraturaPrivata } from "./affinita.js";
import { percentualeLingua } from "./motore_lingue.js";
import { percentualeConMira, parolaNuovaMira, nonGiudicataMira, regolaAccesa } from "./affinita_mira.js";
import { percentualeTesto } from "./composti.js";
import {QUOTA_QUALIFICAZIONE, POSTI_QUALIFICAZIONE, prenotazione,
  ingressoGratis, rimborsaQualificazione, premiaQualificazione} from "./qualificazioni.js";
import {regolaSerie, riservaSerie, nuovaSerie, chiudiManche} from "./serie_torneo.js";
import {leggiRivali, pianoRivale, portafoglioRivale, esisteRivale} from "./rivali.js";
import * as C from "./config.js";
import { aggiornaPlus, statoPlus, chiavePlusMonete, configurato as pagamentiConfigurati, attivi as pagamentiAttivi } from "./pagamenti.js";
import * as L from "./ledger.js";
import { completa as regolePubblicita } from "./pubblicita.js";

const J = (o, st = 200) => new Response(JSON.stringify(o), { status: st, headers: { "content-type": "application/json" } });
const no = (errore, st = 400, extra = {}) => J({ errore, ...extra }, st);
const iso = (t) => new Date(t).toISOString();

// ---------- interruttore delle scritture (feature flag): spento finché la verifica completa non passa
export async function config(st) { return (await st.get("cfg:eco")) || { scritture: false, audit: [] }; }
// Accensione una tantum chiesta da Andrei il 1/12/2026 alle 20:19 («attiva le operazioni con monete»).
// Vale una sola volta: se poi l'admin le spegne dal pannello, restano spente.
export async function attivazioneUnaTantum(st) {
  if (await st.get("cfg:eco:attivazione-20261201")) return;
  const c = await config(st);
  c.scritture = true;
  c.audit = [...(c.audit || []), { t: new Date().toISOString(), chi: "andrei (richiesta in chat)", scritture: true, nota: "accensione una tantum dal codice del server" }].slice(-50);
  await st.put("cfg:eco", c);
  await st.put("cfg:eco:attivazione-20261201", new Date().toISOString());
}
export async function scrittureAttive(st) { return !!(await config(st)).scritture; }
const SPENTE = "Le operazioni con monete non sono ancora attive: le stiamo verificando.";

// Tentativo della partita classica in italiano dei giocatori registrati (taratura privata): stessa regola dell'app e dei
// tornei, cioè i punteggi di Mira sopra il motore di base (eco/affinita_mira.js). Prima qui c'era SOLO il motore di
// base: con la taratura privata accesa i giocatori registrati non vedevano mai i numeri di Mira (cipolla/aglio 28%
// invece di 92%, 14/12/2026).
export async function valutaIpotesi(env, enigma, parola) {
  const esatta = giusta(enigma, parola);
  if (esatta) return {punteggio: 100, esatta};
  const id = typeof enigma.id === "string" ? enigma.id : null;
  let daGiudicare = null;
  // le parole composte («libero professionista») passano per eco/composti.js, che valuta una parola sola alla volta
  const punteggio = await percentualeTesto(env, "it", id, parola, async (pn) => {
    // parola nuova di Mira non giudicata per questo enigma (es. «rucola»): conta come il suo equivalente
    const pb = (id && await parolaNuovaMira(env, "it", id, pn)) || pn;
    const base = await percentualeTorneo(env, enigma.parola, pb, {obbligatoria:true});
    // parola che il gioco conosce ma che Mira non ha giudicato per questo enigma: va nella coda «da giudicare»
    if (id && base != null && await nonGiudicataMira(env, "it", id, pb)) daGiudicare ??= pb;
    return id ? await percentualeConMira(env, "it", id, pb, base) : base;
  }, (p) => giusta(enigma, p));
  return {punteggio, esatta, ...(daGiudicare ? {daGiudicare} : {})};
}

// Coda «da giudicare» (14/12/2026): così nessun buco resta silenzioso. Il passaggio automatico di Mira la legge da
// GET /api/affinita/mira-da-giudicare e giudica quelle coppie; il ripiego intanto è 0% in italiano (niente vecchio motore).
export async function segnaDaGiudicare(st, id, parola, ora) {
  const k = "mdg:" + id + "\t" + parola;
  const v = (await st.get(k)) || {id, parola, n: 0, primo: iso(ora)};
  v.n++; v.ultimo = iso(ora);
  await st.put(k, v);
}

export async function anteprimaAffinita(env, b) {
  const enigma = catalogo.get(b.id) ?? {parola:b.soluzione, forme:b.forme ?? []};
  if (typeof enigma.parola !== "string" || !enigma.parola.trim() || enigma.parola.length > 64 ||
      !Array.isArray(enigma.forme ?? []) || (enigma.forme?.length ?? 0) > 100 ||
      !Array.isArray(b.ipotesi) || b.ipotesi.length > 200 ||
      b.ipotesi.some(t => typeof t !== "string" || !t.trim() || t.length > 64)) return no("Dati della prova non validi.");
  const risultati = [];
  try {
    for (const parola of b.ipotesi) risultati.push({parola, ...await valutaIpotesi(env, enigma, parola)});
  } catch { return no("Percentuali temporaneamente indisponibili.", 503); }
  return J({risultati});
}

export async function affinitaTentativo(cx,b) {
  const {st,uid,ora,env,token} = cx;
  if (!taraturaPrivata(env)) return J({privata:false});
  const parola = typeof b.parola === "string" ? b.parola.normalize("NFC").trim().toLowerCase() : "";
  if (!parola || parola.length > 64) return no("Tentativo non valido.");
  const sfida = b.sessione ? await C.verifica(token,b.sessione) : null;
  if (b.sessione && (!sfida || sfida.k !== "affinita" || sfida.u !== uid || sfida.exp <= ora || sfida.id !== b.enigma))
    return no("Sessione affinità scaduta.",409);
  const enigma = catalogo.get(String(b.enigma || ""));
  if (!enigma) return no("Enigma non disponibile per l’affinità online.",404);
  const giorno = iso(ora).slice(0,10), chiave = "affinita-quota:"+uid;
  const autorizzato = await st.transaction(async txn=>{
    const v = await txn.get(chiave);
    const n = v?.giorno === giorno ? v.n : 0;
    if (n >= 1000) return false;
    await txn.put(chiave,{giorno,n:n+1});
    return true;
  });
  if (!autorizzato) return no("Hai raggiunto il limite giornaliero di tentativi online.",429);
  const sessione = b.sessione || await C.firma(token,{k:"affinita",u:uid,id:enigma.id,exp:ora+4*3600000});
  try {
    const {punteggio, esatta, daGiudicare} = await valutaIpotesi(env, enigma, parola);
    if (daGiudicare) await segnaDaGiudicare(st, enigma.id, daGiudicare, ora).catch(() => {});
    return J({privata:true,sessione,punteggio,esatta});
  } catch {
    return no("Percentuale temporaneamente indisponibile. Riprova.",503);
  }
}

// ================= SALDO E PARTITE =================
export async function economia(cx) {
  const { st, uid } = cx;
  const eco = await L.leggi(st, uid), ant = await L.anteprimaMigrazione(st, uid), cfg = await config(st);
  return J({
    modalita: cfg.scritture ? "scrittura" : "lettura",
    saldo: L.vista(eco),
    anteprima: eco ? null : { monete: ant.monete, xp: ant.xp, rating: ant.rating, ratingVerificato: ant.ratingVerificato },
    confronto: { salvataggioTelefono: { monete: ant.monete, punti: ant.xp }, server: eco ? { monete: eco.monete, xp: eco.xp } : null,
      differenzaMonete: eco ? eco.monete - ant.monete : 0 },
    cronologia: eco ? await L.cronologia(st, uid, 30) : [],
    regole: { versione: C.ECO_VERSIONE, tettoMonetePartiteGiorno: C.TETTO_MONETE_PARTITE_GIORNO },
  });
}
// Evento «monete doppie» / «punti doppi» deciso dall'admin: vale anche per le partite contate dal server
// (prima l'app lo prometteva ma il server dava le monete normali). Il tetto giornaliero resta lo stesso.
async function eventoAttivo(cx) {
  try {
    const rac = cx.env?.RACCOLTA;
    if (!rac) return null;
    const j = await (await rac.get(rac.idFromName("principale")).fetch(new Request("https://x/api/evento"))).json();
    return j?.evento && Date.parse(j.evento.fino) > cx.ora ? j.evento : null;
  } catch (e) { return null; }
}
// Il recupero occupa al massimo un decimo del tetto esistente. Mai un bonus
// extra, mai moltiplicato di nuovo e solo su una rivincita vinta.
const TETTO_RECUPERO = Math.floor(C.TETTO_MONETE_PARTITE_GIORNO / 10);

// Partita risolta: il client manda SOLO l'ID stabile e i fatti della partita; importi calcolati qui.
export async function partitaEsito(cx, b) {
  const { st, uid, ora } = cx;
  if (!(await scrittureAttive(st))) return no(SPENTE, 503, { attivo: false });
  const pid = String(b.partita || "").replace(/[^\w.:-]/g, "").slice(0, 80), enigma = String(b.enigma || "").replace(/[^\w.:-]/g, "").slice(0, 80);
  const { tentativi: tent, indizi: ind, secondi: sec, extraSvelati: extra = 0 } = b;
  if (pid.length < 6 || !enigma) return no("Partita senza identificativo.");
  if (![tent, ind, sec, extra].every(Number.isSafeInteger) || typeof b.risolta !== "boolean" ||
      tent < 1 || tent > 500 || ind < 1 || ind > 5 || sec < 0 || sec > 86400 || extra < 0) return no("Dati della partita non validi.");
  const risolta = b.risolta && sec >= 3;
  const giorno = new Date(ora).toLocaleDateString("sv-SE", { timeZone: "Europe/Rome" });
  const [ev, recupero] = await Promise.all([
    eventoAttivo(cx), risolta && regolaAccesa(cx.env, "funzioni.recupero_premi", ora),
  ]);
  // Gli ID del catalogo sono già disponibili. Per quelli dinamici chiediamo
  // conferma alla Raccolta soltanto se c'è davvero un importo da differire o recuperare.
  const idValido = recupero && b.enigma === enigma;
  const dinamico = idValido && typeof cx.rac === "function" && /^aehtra-[1-9]\d{0,8}$/.test(enigma);
  const ammesso = idValido && catalogo.has(enigma) ? true : dinamico ? null : false;
  const doppieMonete = ev?.tipo === "monete" ? 2 : 1, doppiPunti = ev?.tipo === "punti" ? 2 : 1;
  const registra = (premiabile) => st.transaction(async (txn) => {
    // ripetere la stessa partita restituisce lo stesso esito (idempotenza)
    const chiave = "partita:" + uid + ":" + pid;
    const gia = await txn.get("lk:" + chiave);
    if (gia) {
      // Una ricevuta persa può aver superato una soglia di livello. Il saldo
      // corrente può già includere altre partite e non basta per ricostruirla.
      const eco = await L.leggi(txn, uid), voce = await L.leggiMovimento(txn, uid, gia);
      const ricevuta = voce?.tipo === "partita" && voce.chiave === chiave && voce.rif === enigma &&
        Number.isSafeInteger(voce.xp) && Number.isSafeInteger(voce.xpDopo) &&
        voce.xp >= 0 && voce.xpDopo >= voce.xp;
      return J({ ok: true, duplicato: true, saldo: L.vista(eco),
        ...(ricevuta ? { xpOriginali: voce.xp, xpDopo: voce.xpDopo } : {}) });
    }
    const tk = "tpg:" + giorno + ":" + uid, t = (await txn.get(tk)) || { monete: 0, partite: 0 };
    // Il premio e gli XP maturano una sola volta per enigma.
    const giaRisolto = risolta && await L.giaRisoltoTxn(txn, uid, enigma);
    const base = risolta && t.partite < C.TETTO_PARTITE_GIORNO ? C.moneteDiPartita(tent, ind, extra) : 0;
    const premio = base && !giaRisolto ? base * Math.max(doppieMonete, await bonusOrario(txn, ora)) : 0;
    const spazio = Math.max(0, C.TETTO_MONETE_PARTITE_GIORNO - t.monete);
    const diretto = Math.min(premio, spazio);
    let accantonate = 0, recuperate = 0;
    const residuo = TETTO_RECUPERO - (t.recuperate || 0);
    const ripetizione = giaRisolto && spazio > 0 && residuo > 0 && !t.riscossi?.includes(enigma);
    if (premiabile !== false && base && (premio > diretto || ripetizione)) {
      const eco = await L.leggi(txn, uid);
      const attesa = eco?.premiDifferiti;
      const libere = Math.max(0, C.MONETE_MAX - (eco?.monete || 0) - diretto);
      if (premio > diretto) {
        accantonate = Math.min(premio - diretto, libere);
      } else if (attesa?.monete > 0 && attesa.giorno < giorno) {
        recuperate = Math.min(base, attesa.monete, spazio, residuo, libere);
      }
      if (premiabile === null && (accantonate || recuperate)) return null;
    }
    const monete = diretto + recuperate;
    const xp = risolta && !giaRisolto ? C.xpDiPartita(tent, ind) * doppiPunti : 0;
    const nota = accantonate ? "Monete accantonate: " + accantonate :
      recuperate ? "Di cui recuperate: " + recuperate : undefined;
    const r = await L.muoviTxn(txn, uid, { chiave, tipo: "partita", monete, xp, rif: enigma, nota }, ora);
    if (risolta && !giaRisolto) await txn.put("lk:xp:" + uid + ":" + enigma, r.voce.n);
    const prima = r.eco.premiDifferiti;
    const daRecuperare = (prima?.monete || 0) + accantonate - recuperate;
    if (accantonate || recuperate) {
      // Una sola voce aggregata nel conto, separata dal saldo spendibile.
      // Una richiesta conclusa in ritardo non può retrodatare il credito.
      if (daRecuperare) {
        const ultimo = prima?.giorno || giorno;
        r.eco.premiDifferiti = {monete: daRecuperare, giorno: accantonate && giorno > ultimo ? giorno : ultimo};
      } else {
        delete r.eco.premiDifferiti;
      }
      await txn.put("eco:" + uid, r.eco);
    }
    if (recuperate) {
      t.recuperate = (t.recuperate || 0) + recuperate;
      t.riscossi = [...(t.riscossi || []), enigma];
    }
    await txn.put(tk, { ...t, monete: t.monete + r.voce.monete, partite: t.partite + 1 });
    return J({ ok: true, duplicato: false, monete: r.voce.monete, xp: r.voce.xp, saldo: L.vista(r.eco),
      ...(recupero && (accantonate || recuperate || daRecuperare) ? { accantonate, recuperate, daRecuperare } : {}) });
  });
  const esito = await registra(ammesso);
  if (esito !== null) return esito;
  // Nessuna scrittura nella prima transazione. La verifica remota resta
  // fuori da quella che rilegge saldo, idempotenza e spazio residuo.
  const verifica = await cx.rac("id-premiabile?id=" + enigma).catch(() => null);
  if (typeof verifica?.premiabile !== "boolean") return no("Riprova tra poco.", 503);
  return registra(verifica.premiabile);
}

// ================= ESPANSIONI =================
export async function espansioni(cx) {
  const { st, uid } = cx;
  const r = await cx.rac("espansioni-pubblicate");
  const out = [];
  for (const p of r.pacchetti || []) {
    const mia = await st.get("own:" + uid + ":" + p.id);
    if (mia) {
      const c = await cx.rac("espansione-contenuto?id=" + encodeURIComponent(p.id));
      out.push({ ...p, possiede: true, enigmi: c.enigmi || [] });
    } else out.push({ ...p, possiede: false, enigmi: [] });
  }
  // anche i pacchetti comprati e poi ritirati dallo Shop restano giocabili da chi li ha
  for (const [k] of await st.list({ prefix: "own:" + uid + ":" })) {
    const id = k.split(":").pop();
    if (out.some((x) => x.id === id)) continue;
    const s = await cx.rac("espansione?id=" + encodeURIComponent(id));
    if (!s.vista) continue;
    const c = await cx.rac("espansione-contenuto?id=" + encodeURIComponent(id));
    out.push({ ...s.vista, possiede: true, enigmi: c.enigmi || [] });
  }
  return J({ pacchetti: out, saldo: L.vista(await L.leggi(st, uid)) });
}
export async function espansioneAcquista(cx, b) {
  const { st, uid, ora } = cx;
  const id = String(b.id || "").replace(/[^\w-]/g, "").slice(0, 40);
  if (!id) return no("Pacchetto mancante.");
  if (await st.get("own:" + uid + ":" + id)) {
    const c = await cx.rac("espansione-contenuto?id=" + encodeURIComponent(id));
    return J({ ok: true, gia: true, enigmi: c.enigmi || [], saldo: L.vista(await L.leggi(st, uid)) });
  }
  if (!(await scrittureAttive(st))) return no(SPENTE, 503, { attivo: false });
  const s = await cx.rac("espansione?id=" + encodeURIComponent(id));
  if (!s.vista) return no("Pacchetto non trovato.", 404);
  if (s.vista.stato !== "pronto") return no("Questo pacchetto non è in vendita.", 409);
  const prezzo = Math.floor(+s.vista.prezzoMonete);
  if (!(prezzo >= C.PREZZO_MIN && prezzo <= C.PREZZO_MAX)) return no("Prezzo non valido.", 409);
  const r = await st.transaction(async (txn) => {
    if (await txn.get("own:" + uid + ":" + id)) return { ok: true, gia: true, eco: await txn.get("eco:" + uid) };
    const m = await L.muoviTxn(txn, uid, { chiave: "acq:" + uid + ":" + id, tipo: "espansione", monete: -prezzo, rif: id, nota: s.vista.titolo }, ora);
    if (!m.ok) return m;
    await txn.put("own:" + uid + ":" + id, { t: iso(ora), prezzo, versione: s.vista.versione, voce: m.voce.n });
    return { ok: true, gia: m.duplicato, eco: m.eco };
  });
  if (!r.ok) return no(r.errore, r.codice === "saldo" ? 402 : 409, { saldo: r.saldo, serve: r.serve });
  const c = await cx.rac("espansione-contenuto?id=" + encodeURIComponent(id));
  return J({ ok: true, gia: !!r.gia, pacchetto: { ...s.vista, possiede: true, enigmi: c.enigmi || [] }, enigmi: c.enigmi || [], saldo: L.vista(r.eco) });
}

// ================= TORNEI =================
const TK = (id) => "tr:" + id;
async function attivi(st) { return (await st.get("trAttivi")) || []; }
async function segnaAttivo(txn, id, si) {
  const a = (await txn.get("trAttivi")) || [];
  const n = si ? [...new Set([...a, id])] : a.filter((x) => x !== id);
  await txn.put("trAttivi", n);
}
function condizioniIscrizione(t) {
  const lordo = t.escrow || 0;
  const netto = C.montepremiDa(lordo);
  return {
    incassato: lordo, montepremiAttuale: netto, commissioneAttuale: lordo - netto,
    commissionePercentuale: C.COMMISSIONE_PERCENTUALE, minimo: C.MINIMO_PARTENZA[t.formato],
    premiAttuali: C.premiEffettivi(t.formato, t.capienza, t.iscritti.length, netto),
    iscrizioniFino: t.iscrizioniFino, posti: t.iscritti.length, capienza: t.capienza,
    costoCreazione: t.costo, montepremiMassimo: t.montepremiMassimo, premi: t.premiPrevisti,
  };
}
// I tornei già conclusi possono avere importi di sola presentazione sulle righe
// dei rivali. Correggiamo la vista senza riaprire il torneo né muovere il saldo.
function risultatoPubblico(t) {
  const r = t.risultato;
  if (!r?.montepremi || r.premiAccreditati != null || !t.profiliRivali) return r;
  const esclusi = new Set(t.iscritti.filter(g => t.profiliRivali[g.id]).map(g => g.nick));
  const classifica = r.classifica.map(g => esclusi.has(g.nick) ? {...g, premio: 0} : g);
  return {...r, classifica, premiAccreditati: classifica.reduce((n, g) => n + (g.premio || 0), 0)};
}
function vistaTorneo(t, uid, ora) {
  const io = t.iscritti.find((x) => x.id === uid);
  const base = { id: t.id, ...(t.mondiale ? {mondiale:true} : {}), ...(t.qualificazione ? {qualificazione:true, fascia:t.fascia} : {}), ...(t.finaleCircuito ? {finaleCircuito: true} : {}), formato: t.formato, visibilita: t.visibilita, capienza: t.capienza, posti: t.iscritti.length, stato: t.stato,
    quota: t.quota, costoCreazione: t.costo, montepremi: t.risultato?.montepremi ?? (t.visibilita === "pubblico" ? C.montepremiDa(t.escrow) : 0), montepremiMassimo: t.montepremiMassimo,
    premiati: t.premiPrevisti.length, premi: t.premiPrevisti, creatore: t.creatoreNick, creato: t.creato, iscrizioniFino: t.iscrizioniFino,
    iscritto: !!io, creatoreIo: t.creatore === uid, ...(t.visibilita === "party" && (io || t.creatore === uid) ? { codice: t.codice } : {}),
    ...(t.annullato ? { annullato: t.annullato } : {}), versione: t.versioneRegole };
  if (t.stato === "iscrizioni") {
    if (!t.mondiale && !t.qualificazione && !t.finaleCircuito) Object.assign(base, condizioniIscrizione(t));
    return base;
  }
  base.iniziato = t.iniziato;
  base.iscrittiNick = t.iscritti.map((x) => x.nick);
  if (t.formato === "punteggio") {
    base.enigmiTotali = t.enigmi.length; base.fine = t.fine;
    if (io) base.mio = vistaGiocatorePunteggio(t, uid, ora);
  } else if (t.tabellone) base.tabellone = vistaTabellone(t, uid, ora);
  if (t.risultato) base.risultato = risultatoPubblico(t);
  return base;
}

// --- preventivi firmati
// Il primo classificato del weekend riceve un ticket. La data di sabato
// identifica il premio anche se il primo accesso avviene settimane dopo.
async function ticketWeekend(st, uid, ora) {
  const oggi = new Intl.DateTimeFormat("sv-SE", {timeZone: "Europe/Rome"}).format(new Date(ora));
  for (const [chiave] of await st.list({prefix: "ticket-pendente:"})) {
    const sabato = chiave.slice("ticket-pendente:".length);
    const lunedi = new Date(Date.parse(sabato + "T12:00:00Z") + 2 * 86400000).toISOString().slice(0, 10);
    if (oggi < lunedi) continue;
    await st.transaction(async txn => {
      if (!await txn.get(chiave)) return;
      const tn = await txn.get("tn:" + sabato);
      const podio = Object.entries(tn?.membri || {}).filter(([, m]) => m.p > 0)
        .sort((a, b) => b[1].p - a[1].p || b[1].fatti.length - a[1].fatti.length);
      if (podio.length && (await esisteRivale(txn,podio[0][0]) || await txn.get("u:" + podio[0][0]))) {
        const k = "ticket-weekend:" + podio[0][0];
        const settimane = await txn.get(k) || [];
        if (!settimane.includes(sabato)) await txn.put(k, [...settimane, sabato]);
      }
      await txn.delete(chiave);
    });
  }
  return (await st.get("ticket-weekend:" + uid) || []).length;
}

// Le iscrizioni aprono al quarto qualificato. Il sabato scelto resta stabile durante i rientri.
async function calendarioFinale(st, ora) {
  return st.transaction(async txn => {
    const saldi = await txn.list({prefix:"ticket-weekend:"});
    const qualificati = new Set([...saldi].filter(([,v]) => v.length >= 4).map(([k]) => k.slice("ticket-weekend:".length)));
    let f = await txn.get("circuito:prossima");
    if (!f) {
      // Conserva una finale della versione 601 con prenotazioni ancora valide.
      for (const id of await attivi(txn)) if (id.startsWith("finale")) {
        const t = await txn.get(TK(id));
        if (t?.finaleCircuito && t.stato === "iscrizioni") { f = {id, inizio:t.iscrizioniFino}; break; }
      }
    }
    if (f && Date.parse(f.inizio) > ora) {
      const t = await txn.get(TK(f.id));
      if (!t || t.stato === "iscrizioni") {
        for (const g of t?.iscritti || []) qualificati.add(g.id);
        return {...f, qualificati: qualificati.size};
      }
    }
    if (qualificati.size < 4) return {qualificati: qualificati.size};
    const sabato = new Date(ora + 48*3600000);
    sabato.setUTCHours(18,0,0,0);
    sabato.setUTCDate(sabato.getUTCDate() + (6 - sabato.getUTCDay() + 7) % 7);
    if (+sabato < ora + 48*3600000) sabato.setUTCDate(sabato.getUTCDate()+7);
    let id = "finale" + iso(sabato).slice(0,10).replaceAll("-","");
    // Una finale annullata dall'admin conserva il suo storico.
    while (await txn.get(TK(id))) { sabato.setUTCDate(sabato.getUTCDate()+7); id = "finale" + iso(sabato).slice(0,10).replaceAll("-",""); }
    f = {id, inizio:iso(sabato)};
    await txn.put("circuito:prossima", f);
    return {...f, qualificati:qualificati.size};
  });
}

function calendarioMondiale(ora) {
  const d = new Date(ora);
  function ultimaData(anno) {
    const ultimo = new Date(Date.UTC(anno,11,31,18));
    ultimo.setUTCDate(31 - (ultimo.getUTCDay()+1)%7);
    return ultimo;
  }
  let inizio = ultimaData(d.getUTCFullYear());
  if (+inizio <= ora) inizio = ultimaData(d.getUTCFullYear()+1);
  return {id: "mondiale"+inizio.getUTCFullYear(), inizio:iso(inizio)};
}

export async function collezioneMondiale(cx) {
  const p = await cx.st.get("podio-circuito:"+cx.uid) || {};
  const biglietti = [];
  for (const id of p.mondiali || []) {
    const t = await cx.st.get(TK(id));
    const podio = t ? risultatoPubblico(t)?.classifica?.slice(0,3) || [] : [];
    biglietti.push({id, nome:podio[0]?.nick || cx.nick, data:t?.risultato?.quando || null, podio,
      usatoPer:p.utilizzati?.[id] || null});
  }
  return J({biglietti});
}

async function restituisciTicket(txn, g) {
  if (g.passMondiale) {
    const k = "podio-circuito:"+g.id, p = await txn.get(k);
    if (p?.utilizzati) { delete p.utilizzati[g.passMondiale]; await txn.put(k,p); }
    return;
  }
  if (!g.ticket?.length) return;
  const k = "ticket-weekend:" + g.id;
  await txn.put(k, [...new Set([...(await txn.get(k) || []), ...g.ticket])]);
}

export async function finaleIscriviti(cx, b) {
  const {st, uid, ora} = cx;
  await avanzaTutti(cx);
  await ticketWeekend(st, uid, ora);
  const mondiale = String(b.id || "").startsWith("mondiale");
  const f = mondiale ? calendarioMondiale(ora) : await calendarioFinale(st, ora);
  if (!f.id || b.id !== f.id) return no("Le iscrizioni per questa finale sono chiuse.", 409);
  const k = "ticket-weekend:" + uid;
  const corrente = await st.get(TK(f.id));
  if (corrente?.iscritti.some(g => g.id === uid)) return J({iscritto: true});
  const passLibero = p => p?.mondiali?.find(id => !p.utilizzati?.[id]);
  if (mondiale && !passLibero(await st.get("podio-circuito:"+uid))) return no("Serve un ticket mondiale disponibile.",409);
  if (!mondiale && (await st.get(k) || []).length < 4) return no("Servono quattro ticket del weekend.", 409);
  const n = mondiale ? riservaSerie(8,true) : C.ENIGMI_PUNTEGGIO;
  const riserva = corrente ? null : await cx.rac("torneo-enigmi?pubblico=1&n=" + n + "&min=" + n + "&finale=" + f.id + chiediLingue(b.lingua, "it"));
  if (!corrente && riserva?.enigmi?.length !== n) return no("La finale attende gli enigmi riservati. I tuoi ticket sono al sicuro.", 503);
  const esito = await st.transaction(async txn => {
    const t = await txn.get(TK(f.id)) || {
      id: f.id, rivaliAmmessi:true, finaleCircuito: !mondiale, mondiale, serieAttive: mondiale, formato: mondiale ? "eliminazione" : "punteggio", visibilita: "pubblico", capienza: mondiale ? 8 : 32, costo: 0, quota: 0,
      premiPrevisti: [], montepremiMassimo: 0, escrow: 0, creatore: "sistema", creatoreNick: "Allusive",
      creato: iso(ora), iscrizioniFino: f.inizio, stato: "iscrizioni", iscritti: [], eventi: [],
      enigmiRiserva: riserva.enigmi, enigmi: [], versioneRegole: C.ECO_VERSIONE
    };
    if (t.iscritti.some(g => g.id === uid)) return null;
    if (t.stato !== "iscrizioni" || t.iscritti.length >= t.capienza || ora >= Date.parse(f.inizio)) return "Iscrizioni chiuse.";
    const g = {id: uid, nick: cx.nick, ordine:t.iscritti.length+1, t:iso(ora)};
    if (mondiale) {
      const pk = "podio-circuito:"+uid, p = await txn.get(pk);
      g.passMondiale = passLibero(p);
      if (!g.passMondiale) return "Serve un ticket mondiale disponibile.";
      p.utilizzati = {...p.utilizzati, [g.passMondiale]:f.id};
      await txn.put(pk,p);
    } else {
      const ticket = await txn.get(k) || [];
      if (ticket.length < 4) return "Servono quattro ticket del weekend.";
      g.ticket = ticket.slice(0,4);
      await txn.put(k,ticket.slice(4));
    }
    t.iscritti.push(g); segnaLingua(t, uid, b.lingua);
    await txn.put(TK(f.id), t);
    await txn.put("trm:" + uid + ":" + f.id, 1);
    await segnaAttivo(txn, f.id, true);
    return null;
  });
  if (esito) return no(esito, 409);
  await programmaSveglia(cx);
  return J({iscritto: true});
}

export async function qualificazioneIscriviti(cx,b) {
  const {st,uid,ora} = cx;
  await avanzaTutti(cx);
  const evento = (await calendario(st,ora,cx.fuso)).find(x=>x.fascia===b.fascia);
  if (!evento) return no("Questa fascia è chiusa.",409);
  const chiave = prenotazione(evento.settimana,uid);
  const precedente = await st.get(chiave);
  const prenotata = precedente ? await st.get(TK(precedente)) : null;
  if (prenotata && prenotata.stato !== "iscrizioni") return no("Hai già partecipato questa settimana.",409);
  for (let numero=1;;numero++) {
    const id = evento.fascia + "t" + numero;
    const aperto = await st.get(TK(id));
    if (aperto?.iscritti.some(g=>g.id===uid)) return J({ok:true,id});
    if (aperto && (aperto.stato !== "iscrizioni" || aperto.iscritti.length >= POSTI_QUALIFICAZIONE)) continue;
    const quotaPrevista = await st.get(ingressoGratis(uid)) ? 0 : QUOTA_QUALIFICAZIONE;
    if (!await st.get(chiave) && b.quota !== quotaPrevista) return no("La quota è cambiata. Aggiorna le fasce e riprova.",409);
    const riserva = aperto ? null : await cx.rac("torneo-enigmi?pubblico=1&n=5&min=5&finale="+id + chiediLingue(b.lingua, "it"));
    if (!aperto && riserva.enigmi?.length !== C.ENIGMI_PUNTEGGIO) return no("Questa fascia attende gli enigmi riservati.",503);
    const movimento = crypto.randomUUID();
    const esito = await st.transaction(async txn=>{
      const t = await txn.get(TK(id)) || {
        id, rivaliAmmessi:true, qualificazione:evento.settimana, fascia:evento.fascia, formato:"punteggio", visibilita:"pubblico",
        capienza:POSTI_QUALIFICAZIONE, costo:0, quota:0, premiPrevisti:[], montepremiMassimo:0, escrow:0,
        creatore:"sistema", creatoreNick:"Allusive", creato:iso(ora), iscrizioniFino:evento.inizio, stato:"iscrizioni",
        iscritti:[], eventi:[], enigmiRiserva:riserva?.enigmi, enigmi:[], versioneRegole:C.ECO_VERSIONE
      };
      const precedente = await txn.get(chiave);
      if (precedente === id) return {ok:true};
      const prima = precedente ? await txn.get(TK(precedente)) : null;
      if (prima && prima.stato !== "iscrizioni") return {errore:"Hai già partecipato questa settimana."};
      if (t.stato !== "iscrizioni" || t.iscritti.length >= t.capienza) return {prossimo:true};
      let giocatore = prima?.iscritti.find(g=>g.id===uid);
      if (giocatore) {
        prima.iscritti = prima.iscritti.filter(g=>g.id!==uid);
        await txn.put(TK(prima.id),prima);
        await txn.delete("trm:"+uid+":"+prima.id);
      } else {
        const gratis = !!await txn.get(ingressoGratis(uid));
        const quota = gratis ? 0 : QUOTA_QUALIFICAZIONE;
        if (b.quota !== quota) return {errore:"La quota è cambiata. Aggiorna le fasce e riprova."};
        if (quota && !await scrittureAttive(txn)) return {errore:SPENTE};
        if (quota) {
          const addebito = await L.muoviTxn(txn,uid,{chiave:"q-iscrizione:"+movimento,
            tipo:"torneo-iscrizione",monete:-quota,rif:id},ora);
          if (!addebito.ok) return addebito;
        } else await txn.delete(ingressoGratis(uid));
        giocatore = {id:uid,nick:cx.nick,quotaPagata:quota,gratis,movimento};
      }
      t.iscritti.push({...giocatore,ordine:Math.max(0,...t.iscritti.map(g=>g.ordine))+1,t:iso(ora)});
      segnaLingua(t,uid,b.lingua);
      await txn.put(TK(id),t);
      await txn.put(chiave,id);
      await txn.put("trm:"+uid+":"+id,1);
      await segnaAttivo(txn,id,true);
      return {ok:true};
    });
    if (esito.prossimo) continue;
    if (!esito.ok) return no(esito.errore,esito.codice==="saldo"?402:409);
    await programmaSveglia(cx);
    return J({ok:true,id,saldo:L.vista(await L.leggi(st,uid))});
  }
}

export async function tornei(cx) {
  const { st, uid, ora } = cx;
  await avanzaTutti(cx);
  const out = [];
  for (const id of await attivi(st)) {
    const t = await st.get(TK(id)); if (!t) continue;
    if (await st.get("trh:" + uid + ":" + id)) continue; // nascosto da questo giocatore
    const mio = t.creatore === uid || t.iscritti.some((x) => x.id === uid);
    if (t.visibilita === "party" && !mio) continue;
    out.push(vistaTorneo(t, uid, ora));
  }
  for (const [k] of await st.list({ prefix: "trm:" + uid + ":", reverse: true, limit: 20 })) {
    const id = k.split(":").pop(); if (out.some((x) => x.id === id)) continue;
    if (await st.get("trh:" + uid + ":" + id)) continue;
    const t = await st.get(TK(id)); if (t) out.push(vistaTorneo(t, uid, ora));
  }
  // costo per visibilità → formato → capienza (come lo legge l'app)
  const regole = {};
  for (const v of C.VISIBILITA) { regole[v] = {}; for (const f of C.FORMATI) { regole[v][f] = {}; for (const c of C.CAPIENZE[v][f]) regole[v][f][c] = C.COSTO_CREAZIONE[v][f][c]; } }
  const capienze = [...new Set([...C.CAPIENZE.pubblico.punteggio, ...C.CAPIENZE.pubblico.eliminazione])].sort((a, b) => a - b);
  // dirette: tornei pubblici in corso (solo nomi dei giocatori e formato; nessuna parola né indizio)
  const partite_live = [];
  for (const id of await attivi(st)) {
    const t = await st.get(TK(id));
    if (!t || t.stato !== "in_corso" || t.visibilita !== "pubblico") continue;
    partite_live.push({ id: t.id, giocatori: t.iscritti.slice(0, 6).map((x) => "@" + x.nick),
      formato: (t.formato === "eliminazione" ? "Eliminazione" : "Punteggio") + " · " + t.iscritti.length + " giocatori" });
  }
  const ticket = await ticketWeekend(st, uid, ora);
  const f = await calendarioFinale(st, ora), prenotata = out.find(t => t.id === f.id);
  const finale = {...f, iscritto: !!prenotata?.iscritto, aperta: !!f.id && (!prenotata || prenotata.stato === "iscrizioni" && prenotata.posti < prenotata.capienza)};
  const orari = await orariLocali(st, await calendario(st,ora,cx.fuso), cx.fuso);
  const scelta = orari[0] ? await st.get(prenotazione(orari[0].settimana,uid)) : null;
  const qualifica = {quota: await st.get(ingressoGratis(uid)) ? 0 : QUOTA_QUALIFICAZIONE, scelta,
    fasce:orari.map(f=>({...f, tabelloni:out.filter(t=>t.fascia===f.fascia && t.stato==="iscrizioni")}))};
  await messaggiFasce(st,qualifica,ora,cx.lingua);
  const premio = await st.get("podio-circuito:" + uid);
  const m = calendarioMondiale(ora), tab = out.find(t=>t.id===m.id);
  const mondiale = {...m, iscritto:!!tab?.iscritto, disponibile:!!premio?.mondiali?.some(id=>!premio.utilizzati?.[id]),
    aperta: !tab || tab.stato === "iscrizioni" && tab.posti < tab.capienza};
  return J({ regole, capienze, capienzePer: C.CAPIENZE, dettaglio: C.regolePubbliche(), versione: C.ECO_VERSIONE, tornei: out, scritture: await scrittureAttive(st),
    regoleGioco: await regoleTorneo(st), circuito_annuale: { ticket_settimanali: ticket, finale, mondiale, premio, qualifica }, partite_live });
}
const partePieno = async st => (await st.get("cfg:torneo-pieno:v1"))?.attivo !== false;
async function regoleTorneo(st) {
  if (await partePieno(st)) return REGOLE_PUBBLICHE;
  return REGOLE_PUBBLICHE.map(r=>r.replace("il torneo parte appena è pieno; ", ""));
}
export const REGOLE_PUBBLICHE = [
  "Gli enigmi li sceglie il server; nessuno vede la soluzione prima di aver finito il proprio enigma.",
  `Ogni enigma ha ${C.SECONDI_ENIGMA} secondi dal momento in cui lo apri; il tempo non si ferma se esci dall'app.`,
  "Riconnessione: rientrando ritrovi l'enigma dove l'avevi lasciato, con il tempo che resta.",
  "Abbandono: chi esce dal torneo resta in classifica con i punti già fatti e non riprende la quota.",
  "Punteggio: vince chi fa più punti; a parità chi ha risolto più enigmi, poi chi ha impiegato meno tempo; se resta tutto uguale è pari merito e i premi di quelle posizioni si dividono (il resto della divisione va a chi si è iscritto prima).",
  "Nei nuovi tabelloni si gioca al meglio di 3, in semifinale e finale di 5. Nel Mondiale si gioca al meglio di 5, in semifinale di 7 e in finale di 10. A parità nella serie si confrontano indizi, tentativi e tempo totali, poi ordine di iscrizione.",
  `Tabelloni precedenti: in ogni sfida vince chi risolve con meno indizi, poi meno tentativi, poi meno tempo; se resta pari si gioca uno spareggio (massimo ${C.SPAREGGI_MAX}), poi passa chi si è iscritto prima. Chi non apre l'enigma entro il tempo perde la sfida.`,
  `Iscrizioni aperte ${C.ISCRIZIONI_ORE} ore: il torneo parte appena è pieno; alla scadenza parte con almeno ${C.MINIMO_PARTENZA.punteggio} iscritti, altrimenti è annullato e tutti sono rimborsati (anche il costo di creazione).`,
  "Il creatore può annullare finché nessuno si è iscritto (gli torna il costo di creazione). Dopo, solo l'admin può annullare: tutte le quote e il costo tornano indietro.",
  "Il Party con amici non ha quota né montepremi e non cambia il rating.",
];
export async function torneoPreventivo(cx, b) {
  const { uid, ora, token } = cx;
  const p = C.preventivoTorneo(String(b.visibilita || ""), String(b.formato || ""), Math.floor(+b.capienza || 0), b.ingressoLibero === true);
  if (!p) return no("Formato, visibilità o numero di posti non consentiti.");
  const nonce = await C.firma(token, { k: "crea", u: uid, p: { v: p.visibilita, f: p.formato, c: p.capienza, libero: b.ingressoLibero === true }, costo: p.costo, quota: p.quota, mp: p.montepremi, ver: C.ECO_VERSIONE, exp: ora + C.NONCE_SCADENZA_MS, n: crypto.randomUUID() });
  return J({ ...p, nonce, scade: iso(ora + C.NONCE_SCADENZA_MS) });
}
async function leggiNonce(cx, nonce, tipo) {
  const c = await C.verifica(cx.token, nonce);
  if (!c || c.k !== tipo || c.u !== cx.uid) return { errore: "Preventivo non valido: richiedine uno nuovo.", status: 400 };
  if (c.ver !== C.ECO_VERSIONE) return { errore: "Le regole sono cambiate: richiedi un nuovo preventivo.", status: 409 };
  return { c };
}
function codiceParty() {
  const A = "ABCDEFGHJKMNPQRSTUVWXYZ23456789", r = crypto.getRandomValues(new Uint8Array(6));
  return [...r].map((x) => A[x % A.length]).join("");
}
export async function torneoCrea(cx, b) {
  const { st, uid, ora } = cx;
  const nonce = String(b.preventivo || b.nonce || "");
  const { c, errore, status } = await leggiNonce(cx, nonce, "crea");
  if (errore) return no(errore, status);
  const nk = "nz:" + c.n;
  // stesso preventivo inviato due volte: restituisce il torneo già creato
  const usato = await st.get(nk);
  if (usato) { const t = await st.get(TK(usato)); return J({ ok: true, gia: true, torneo: t ? vistaTorneo(t, uid, ora) : null }); }
  if (c.exp < ora) return no("Preventivo scaduto: richiedine uno nuovo.", 409);
  const p = C.preventivoTorneo(c.p.v, c.p.f, c.p.c, c.p.libero === true); // ricalcolo
  if (!p || p.costo !== c.costo || p.quota !== c.quota || p.montepremi !== c.mp) return no("I costi sono cambiati: richiedi un nuovo preventivo.", 409);
  if (p.costo > 0 && !(await scrittureAttive(st))) return no(SPENTE, 503, { attivo: false });
  // enigmi scelti dal server (tenuti nascosti nel torneo); fuori dalla transazione perché stanno nella Raccolta
  const quanti = p.formato === "punteggio" ? C.ENIGMI_PUNTEGGIO
    : p.visibilita === "party" ? (p.capienza === 8 ? 13 : 10) : riservaSerie(p.capienza, false);
  // tornei pubblici (monete in palio): enigmi che i telefoni non hanno; Party: enigmi approvati del gioco
  const e = await cx.rac("torneo-enigmi?n=" + quanti + "&min=" + quanti + (p.visibilita === "pubblico" ? "&pubblico=1" + chiediLingue(b.lingua, "it") : chiediLingue(b.lingua)));
  if (!e.enigmi || e.enigmi.length < quanti) return no(p.visibilita === "pubblico" ? "Ora non ci sono abbastanza enigmi riservati ai tornei: riprova più tardi." : "Non ci sono abbastanza enigmi approvati per un torneo ora.", 503);
  const r = await st.transaction(async (txn) => {
    const ancora = await txn.get(nk);
    if (ancora) return { gia: true, id: ancora };
    const id = "t" + ora.toString(36) + crypto.getRandomValues(new Uint8Array(3)).reduce((s, x) => s + x.toString(16).padStart(2, "0"), "");
    if (p.costo > 0) {
      const m = await L.muoviTxn(txn, uid, { chiave: "tc:" + uid + ":" + id, tipo: "torneo-creazione", monete: -p.costo, rif: id }, ora);
      if (!m.ok) return m;
    }
    const t = { id, rivaliAmmessi:p.visibilita==="pubblico", serieAttive: p.formato === "eliminazione", formato: p.formato, visibilita: p.visibilita, capienza: p.capienza, costo: p.costo, quota: p.quota, premiPrevisti: p.premi, montepremiMassimo: p.montepremi,
      creatore: uid, creatoreNick: cx.nick, creato: iso(ora), iscrizioniFino: iso(ora + C.ISCRIZIONI_ORE * 3600000), stato: "iscrizioni", iscritti: [], escrow: 0,
      enigmiRiserva: e.enigmi, enigmi: [], versioneRegole: C.ECO_VERSIONE, eventi: [{ t: iso(ora), cosa: "creato da @" + cx.nick }] };
    segnaLingua(t, uid, b.lingua);
    if (p.visibilita === "party") { t.codice = codiceParty(); t.iscritti.push({ id: uid, nick: cx.nick, ordine: 1, t: iso(ora) }); await txn.put("trc:" + t.codice, id); }
    await txn.put(TK(id), t); await txn.put(nk, id); await segnaAttivo(txn, id, true);
    await txn.put("trm:" + uid + ":" + id, 1);
    return { ok: true, id };
  });
  if (r.ok === false) return no(r.errore, r.codice === "saldo" ? 402 : 409, { saldo: r.saldo, serve: r.serve });
  await programmaSveglia(cx);
  const t = await st.get(TK(r.id));
  return J({ ok: true, gia: !!r.gia, torneo: vistaTorneo(t, uid, ora), saldo: L.vista(await L.leggi(st, uid)) });
}
async function trovaTorneo(st, b) {
  if (b.codice) { const id = await st.get("trc:" + String(b.codice).toUpperCase().replace(/[^A-Z0-9]/g, "")); return id ? st.get(TK(id)) : null; }
  return st.get(TK(String(b.id || "").replace(/[^\w]/g, "").slice(0, 40)));
}
export async function torneoPreventivoIscrizione(cx, b) {
  const { st, uid, ora } = cx;
  await avanzaTutti(cx);
  const t = await trovaTorneo(st, b);
  if (!t) return no("Torneo non trovato.", 404);
  if (t.finaleCircuito || t.mondiale || t.qualificazione) return no("Per questo torneo serve l’ingresso con ticket.", 409);
  if (t.stato !== "iscrizioni") return no("Le iscrizioni sono chiuse.", 409);
  if (t.iscritti.some((x) => x.id === uid)) return no("Sei già iscritto.", 409);
  if (t.iscritti.length >= t.capienza) return no("Il torneo è pieno.", 409);
  if (t.visibilita === "party" && String(b.codice || "").toUpperCase() !== t.codice) return no("Per un Party serve il codice dell'amico che l'ha creato.", 403);
  const nonce = await C.firma(cx.token, { k: "iscr", u: uid, t: t.id, quota: t.quota, ingressi: t.ingressi?.[uid] || 0, ver: C.ECO_VERSIONE, exp: ora + C.NONCE_SCADENZA_MS, n: crypto.randomUUID() });
  return J({ id: t.id, quota: t.quota, ...condizioniIscrizione(t),
    nonce, scade: iso(ora + C.NONCE_SCADENZA_MS) });
}
export async function torneoUnisciti(cx, b) {
  const { st, uid, ora } = cx;
  const { c, errore, status } = await leggiNonce(cx, String(b.preventivo || b.nonce || ""), "iscr");
  if (errore) return no(errore, status);
  if (b.id && String(b.id) !== c.t) return no("Il preventivo è di un altro torneo.", 400);
  await avanzaTutti(cx);
  const r = await st.transaction(async (txn) => {
    const t = await txn.get(TK(c.t));
    if (!t) return { errore: "Torneo non trovato.", status: 404 };
    if (t.iscritti.some((x) => x.id === uid)) return { ok: true, gia: true };
    if (t.finaleCircuito || t.mondiale || t.qualificazione) return {errore: "Per questo torneo serve l’ingresso con ticket.", status: 409};
    if (c.exp < ora) return { errore: "Preventivo scaduto: richiedine uno nuovo.", status: 409 };
    if (t.stato !== "iscrizioni") return { errore: "Le iscrizioni sono chiuse.", status: 409 };
    if (t.iscritti.length >= t.capienza) return { errore: "Il torneo è pieno.", status: 409 };
    if (t.quota !== c.quota) return { errore: "La quota è cambiata: richiedi un nuovo preventivo.", status: 409 };
    if (t.quota > 0) {
      if (!(await scrittureAttive(txn))) return { errore: SPENTE, status: 503 };
    }
    // ogni iscrizione ha il suo numero: chi esce prima dell'inizio e rientra paga di nuovo (e il rimborso precedente resta unico)
    t.ingressi = t.ingressi || {};
    // L’uscita invalida anche le altre conferme già in viaggio dallo stesso
    // giocatore. Per rientrare dopo il rimborso serve un preventivo nuovo.
    if ((c.ingressi ?? 0) !== (t.ingressi[uid] || 0)) return { errore: "Preventivo scaduto: richiedine uno nuovo.", status: 409 };
    const volta = (t.ingressi[uid] || 0) + 1;
    if (t.quota > 0) {
      const m = await L.muoviTxn(txn, uid, { chiave: "tq:" + uid + ":" + t.id + ":" + volta, tipo: "torneo-iscrizione", monete: -t.quota, rif: t.id }, ora);
      if (!m.ok) return m;
      if (!m.duplicato) t.escrow += t.quota;
    }
    t.ingressi[uid] = volta;
    t.iscritti.push({ id: uid, nick: cx.nick, ordine: t.iscritti.length + 1, t: iso(ora), volta });
    segnaLingua(t, uid, b.lingua);
    t.eventi.push({ t: iso(ora), cosa: "@" + cx.nick + " si iscrive" });
    await txn.put(TK(t.id), t); await txn.put("trm:" + uid + ":" + t.id, 1);
    return { ok: true, pieno: t.iscritti.length >= t.capienza };
  });
  if (r.ok === false || r.errore) return no(r.errore, r.codice === "saldo" ? 402 : r.status || 409, { saldo: r.saldo, serve: r.serve });
  if (r.pieno) await avanza(cx, c.t);
  const t = await st.get(TK(c.t));
  return J({ ok: true, gia: !!r.gia, torneo: vistaTorneo(t, uid, ora), saldo: L.vista(await L.leggi(st, uid)) });
}

// --- avvio, annullamento, rimborsi, premi
async function rimborsaTutti(txn, t, ora, motivo, rimborsaCreazione) {
  if (t.qualificazione) for (const g of t.iscritti) await rimborsaQualificazione(txn,t,g,ora);
  if (t.finaleCircuito || t.mondiale) for (const g of t.iscritti) await restituisciTicket(txn, g);
  for (const g of t.iscritti) if (t.quota > 0)
    await L.muoviTxn(txn, g.id, { chiave: "rq:" + g.id + ":" + t.id + ":" + (g.volta || 1), tipo: "torneo-rimborso", monete: t.quota, rif: t.id, nota: motivo }, ora);
  if (rimborsaCreazione && t.costo > 0)
    await L.muoviTxn(txn, t.creatore, { chiave: "rc:" + t.creatore + ":" + t.id, tipo: "torneo-rimborso-creazione", monete: t.costo, rif: t.id, nota: motivo }, ora);
  t.escrow = 0;
}
export async function annullaTorneo(cx, id, chi, motivo, daAdmin) {
  const { st, ora } = cx;
  const r = await st.transaction(async (txn) => {
    const t = await txn.get(TK(id));
    if (!t) return { errore: "Torneo non trovato.", status: 404 };
    if (t.stato === "annullato") return { ok: true, gia: true };
    if (t.stato === "concluso") return { errore: "Il torneo è già concluso.", status: 409 };
    if (!daAdmin) {
      if (t.creatore !== chi) return { errore: "Solo chi l'ha creato può annullarlo.", status: 403 };
      const altri = t.iscritti.filter((x) => x.id !== chi).length;
      if (t.stato !== "iscrizioni" || altri > 0) return { errore: "Ci sono già iscritti: può annullarlo solo l'admin.", status: 409 };
    }
    await rimborsaTutti(txn, t, ora, motivo, true);
    t.stato = "annullato"; t.annullato = { quando: iso(ora), motivo: String(motivo || "").slice(0, 200), da: daAdmin ? "admin" : "creatore" };
    t.eventi.push({ t: iso(ora), cosa: "annullato: " + t.annullato.motivo });
    await txn.put(TK(id), t); await segnaAttivo(txn, id, false);
    return { ok: true };
  });
  return r;
}
function prendiEnigma(t) { const e = t.enigmiRiserva.shift(); if (e) t.enigmi.push(e); return e; }
function mescola(a) { const v = [...a]; for (let i = v.length - 1; i > 0; i--) { const j = crypto.getRandomValues(new Uint32Array(1))[0] % (i + 1); [v[i], v[j]] = [v[j], v[i]]; } return v; }

// Dopo la scadenza completiamo solo i posti necessari alla partenza.
async function completaIscrizioni(tx, t, ora) {
  const minimo = Math.min(t.capienza, C.MINIMO_PARTENZA[t.formato]);
  if (t.iscritti.length >= minimo) return;
  const disponibili = mescola(await leggiRivali(tx));
  const scritture = await scrittureAttive(tx);
  for (const p of disponibili) {
    if (t.iscritti.length >= minimo) break;
    const id = 'bot:'+p.id;
    if (t.iscritti.some(g=>g.id===id)) continue;
    const g = {id, nick:p.nick, rivale:p.id, ordine:1+Math.max(0,...t.iscritti.map(g=>g.ordine)), t:iso(ora)};
    if (t.mondiale) {
      const k='podio-circuito:'+id, podio=await tx.get(k);
      g.passMondiale=podio?.mondiali?.find(pass=>!podio.utilizzati?.[pass]);
      if (!g.passMondiale) continue;
      podio.utilizzati={...podio.utilizzati,[g.passMondiale]:t.id};
      await tx.put(k,podio);
    } else if (t.finaleCircuito) {
      const k='ticket-weekend:'+id, saldo=await tx.get(k) || [];
      if (saldo.length<4) continue;
      g.ticket=saldo.slice(0,4);
      await tx.put(k,saldo.slice(4));
    } else {
      if (t.qualificazione && await tx.get(prenotazione(t.qualificazione,id))) continue;
      const gratis=t.qualificazione && !!await tx.get(ingressoGratis(id));
      const quota=t.qualificazione ? (gratis?0:QUOTA_QUALIFICAZIONE) : t.quota;
      if (quota) {
        if (!scritture) continue;
        const saldo=await portafoglioRivale(tx,id,ora);
        if (saldo.monete<quota) continue;
        const esito=await L.muoviTxn(tx,id,{chiave:'tq:'+id+':'+t.id+':1',tipo:'torneo-iscrizione',monete:-quota,rif:t.id},ora);
        if (!esito.ok) continue;
        if (!t.qualificazione && !esito.duplicato) t.escrow+=quota;
      }
      if (t.qualificazione) {
        Object.assign(g,{quotaPagata:quota,gratis, movimento:t.id+':'+id});
        if (gratis) await tx.delete(ingressoGratis(id));
        await tx.put(prenotazione(t.qualificazione,id),t.id);
      }
    }
    t.iscritti.push(g);
    (t.profiliRivali ||= {})[id]=p;
  }
}

// Le mosse seguono l'orologio della manche, anche se la sveglia arriva in ritardo.
// Ogni tentativo attraversa lo stesso giudice usato per le mosse dei giocatori.
async function giocaRivaliTorneo(tx,t,ora) {
  if (!t.profiliRivali || t.stato!=='in_corso') return;
  for (const [id,profilo] of Object.entries(t.profiliRivali)) {
    const punteggio=t.formato==='punteggio';
    const sfida=punteggio ? null : t.tabellone.sfide.at(-1).find(s=>!s.bye && !s.vincitore && (s.a===id || s.b===id));
    if (!punteggio && (!sfida || ora<sfida.inizio || sfida.enigma<0)) continue;
    const inizio=punteggio ? Date.parse(t.iniziato) : sfida.inizio;
    let apre=inizio;
    const prima=punteggio ? 0 : sfida.enigma;
    const fine=punteggio ? t.enigmi.length : prima+1;
    for (let i=prima;i<fine && apre<=ora;i++) {
      const muovi=(azione,quando,parola) => punteggio
        ? mossaPunteggio(t,id,{indice:i,azione,parola},quando)
        : mossaEliminazione(t,id,{mano:i,azione,parola},quando);
      if (sfida?.serie) sfida.serie.presenti={...sfida.serie.presenti,[id]:true};
      let x=punteggio ? t.giocatori[id].enigmi[i] : sfida.g[id];
      if (!x) {
        muovi('apri',apre);
        x=punteggio ? t.giocatori[id].enigmi[i] : sfida.g[id];
      }
      if (!x) break;
      if (!x.finito) {
        const piano=x.piano ||= pianoRivale(inLingua(t.enigmi[i],"it"),profilo,{torneo:true});
        const ultimo=Math.min(C.SECONDI_ENIGMA, (piano.at(-1)?.secondi ?? 0)+1);
        const tracce=[];
        for (const m of piano.slice(x.tentativi)) {
          const quando=x.inizio+m.secondi*1000;
          if (quando>ora || m.secondi>C.SECONDI_ENIGMA) break;
          while (x.indizi<m.indizi) muovi('indizio',quando);
          const esito=muovi('prova',quando,m.parola);
          if (esito.traccia) tracce.push({uid:id,ordine:x.tentativi,parola:m.parola,affinita:esito.giusta?100:null});
          if (x.finito) break;
        }
        if (sfida && tracce.length) {
          const k='cielo-duello:'+t.id+':'+i;
          await tx.put(k,[...(await tx.get(k) || []),...tracce]);
        }
        if (!x.finito && x.inizio+ultimo*1000<=ora) muovi('arrenditi',x.inizio+ultimo*1000);
        if (x.finito) delete x.piano;
      }
      if (!x.finito) break;
      apre=x.inizio+((x.secondi || 0)+1)*1000;
    }
  }
}

// Prima dell'inizio: gli enigmi tenuti da parte che mancano nella lingua di un iscritto si cambiano con altri che ci sono
// per tutti (25/12/2026). Si rifà a ogni nuova iscrizione o cambio di lingua; a torneo partito gli enigmi non cambiano più.
async function allineaEnigmi(cx, id) {
  const { st } = cx, t = await st.get(TK(id));
  if (t?.stato !== "iscrizioni" || !cx.rac) return;
  const lingue = lingueTorneo(t), fuori = (x) => (x.enigmiRiserva || []).filter((e) => !copre(e, lingue)).map((e) => e.id);
  const via = fuori(t);
  if (!lingue.length || !via.length) return;
  const pubblico = t.visibilita === "pubblico";
  const r = await cx.rac("torneo-enigmi?n=" + via.length + "&min=" + via.length + (pubblico ? "&pubblico=1&libera=" + via.join(",") : "") +
    "&via=" + t.enigmiRiserva.map((e) => e.id).join(",") + chiediLingue(...lingue)).catch(() => null);
  const nuovi = r?.enigmi || [];
  if (!nuovi.length) return; // resta com'era: si riprova al prossimo passaggio
  await st.transaction(async (txn) => {
    const x = await txn.get(TK(id));
    if (x?.stato !== "iscrizioni") return;
    const da = new Set(fuori(x)), coda = [...nuovi];
    x.enigmiRiserva = x.enigmiRiserva.map((e) => (da.has(e.id) && coda.length ? coda.shift() : e));
    await txn.put(TK(id), x);
  });
}

// Fa avanzare UN torneo secondo l'orologio del server (idempotente: chiamarlo due volte non cambia niente)
export async function avanza(cx, id) {
  const { st, ora } = cx;
  await allineaEnigmi(cx, id);
  return st.transaction(async (txn) => {
    const t = await txn.get(TK(id));
    if (!t || t.stato === "annullato" || t.stato === "concluso") { if (t) await segnaAttivo(txn, id, false); return; }
    if (t.stato === "iscrizioni") {
      const pieno = t.iscritti.length >= t.capienza, scaduto = ora >= Date.parse(t.iscrizioniFino);
      if (!scaduto && (t.finaleCircuito || t.mondiale || t.qualificazione || !pieno)) return;
      if (!scaduto && !await partePieno(txn)) return;
      if (scaduto && t.rivaliAmmessi && t.visibilita==="pubblico" && t.iscritti.length)
        await completaIscrizioni(txn,t,ora);
      if (!pieno && t.iscritti.length < C.MINIMO_PARTENZA[t.formato]) {
        await rimborsaTutti(txn, t, ora, "iscritti insufficienti alla scadenza", true);
        t.stato = "annullato"; t.annullato = { quando: iso(ora), motivo: "iscritti insufficienti", da: "sistema" };
        await txn.put(TK(id), t); await segnaAttivo(txn, id, false); return;
      }
      t.stato = "in_corso"; t.iniziato = iso(ora);
      if (t.formato === "punteggio") {
        for (let i = 0; i < C.ENIGMI_PUNTEGGIO; i++) prendiEnigma(t);
        t.fine = iso(ora + (t.enigmi.length * C.SECONDI_ENIGMA + 1800) * 1000); // tutti gli enigmi entro mezz'ora oltre il tempo di gioco
        t.giocatori = {}; for (const g of t.iscritti) t.giocatori[g.id] = { enigmi: [] };
      } else {
        const tab = C.generaTabellone(mescola(t.iscritti.map((x) => x.id)));
        t.tabellone = { dimensione: tab.dimensione, turni: tab.turni, turno: 1, sfide: [] };
        apriTurno(t, tab.turno1, ora);
      }
      t.eventi.push({ t: iso(ora), cosa: "inizia con " + t.iscritti.length + " giocatori" });
    }
    await giocaRivaliTorneo(txn,t,ora);
    if (t.formato === "punteggio") avanzaPunteggio(t, ora); else avanzaEliminazione(t, ora);
    if (t.stato === "da_premiare") await premia(txn, t, ora);
    await txn.put(TK(id), t);
    if (t.stato === "concluso" || t.stato === "annullato") await segnaAttivo(txn, id, false);
  });
}
export async function avanzaTutti(cx) { for (const id of await attivi(cx.st)) await avanza(cx, id); }

// Classifica dei soli giocatori veri, con le posizioni ricalcolate (i pari merito restano tali).
function classificaSenzaRivali(t, classifica) {
  const veri = [];
  for (const g of classifica) {
    if (t.profiliRivali?.[g.id]) continue;
    const prima = veri.at(-1);
    veri.push({...g, posizione: prima && prima.posizioneOriginale === g.posizione ? prima.posizione : veri.length + 1, posizioneOriginale: g.posizione});
  }
  return veri;
}
async function premia(txn, t, ora) {
  let classifica;
  if (t.formato === "punteggio") {
    classifica = C.classificaPunteggio(t.iscritti.map((g) => {
      const s = statPunteggio(t, g.id); return { id: g.id, nick: g.nick, ordine: g.ordine, punti: s.punti, risolti: s.risolti, tempo: s.tempo };
    }));
  } else classifica = classificaEliminazione(t);
  const pubblico = t.visibilita === "pubblico";
  const montepremi = pubblico ? C.montepremiDa(t.escrow) : 0;
  const premi = pubblico ? C.premiEffettivi(t.formato, t.capienza, t.iscritti.length, montepremi) : [];
  // I rivali simulati restano in classifica, ma le monete del montepremi vanno solo ai giocatori
  // veri, in ordine tra loro: chi segue un rivale prende il premio del posto che il rivale occupa.
  const veri = classificaSenzaRivali(t, classifica);
  for (const g of veri) await conta(txn,g.id,"gara:"+t.id,{tornei:1,...piazzamento(g.posizione)},ora);
  // La classifica espone l’incremento registrato, anche a ridosso del tetto del saldo.
  const accrediti = new Map();
  for (const [id, m] of Object.entries(C.distribuisciPremi(veri, premi))) if (m > 0) {
    const movimento = await L.muoviTxn(txn, id, { chiave: "tp:" + id + ":" + t.id, tipo: "torneo-premio", monete: m, rif: t.id, nota: "piazzamento nel torneo" }, ora);
    accrediti.set(id, movimento.voce?.monete ?? 0);
  }
  if (t.qualificazione) await premiaQualificazione(txn,t,classifica,veri);
  if (t.finaleCircuito) {
    // Pari punti, soluzioni e tempo: vale l'ordine di iscrizione già usato dalla classifica.
    // Il podio dei rivali resta visibile (e li porta al Mondiale), ma giorni senza video e ticket
    // spettano anche ai primi tre giocatori veri, nell'ordine tra loro.
    const podioVeri = veri.filter(g=>g.risolti).slice(0,3).map(g=>g.id);
    for (const [i, g] of classifica.entries()) {
      g.posizione = i + 1;
      const rivale = !!t.profiliRivali?.[g.id];
      const posto = rivale ? i : podioVeri.indexOf(g.id);
      if (posto < 0 || posto >= 3 || !g.risolti) continue;
      const giorni = [30, 7, 3][posto];
      g.premioCircuito = (posto === 0 ? "Ticket mondiale · " : "") + giorni + " giorni senza video";
      if (rivale && i >= 3) continue;
      const k = "podio-circuito:" + g.id, p = await txn.get(k) || {};
      p.senzaVideoFino = Math.max(ora, p.senzaVideoFino || 0) + giorni * 86400000;
      if (posto === 0) p.mondiali = [...new Set([...(p.mondiali || []), t.id])];
      await txn.put(k, p);
    }
  }
  t.risultato = { classifica: classifica.map((g) => ({ nick: g.nick, posizione: g.posizione, ...(g.punti != null ? { punti: g.punti, risolti: g.risolti, tempo: g.tempo } : {}), ...(g.premioCircuito ? {premioCircuito:g.premioCircuito} : {}), premio: accrediti.get(g.id) ?? 0 })),
    ...(montepremi ? { premiAccreditati: [...accrediti.values()].reduce((n, m) => n + m, 0) } : {}),
    montepremi, trattenuta: pubblico ? t.escrow - montepremi : 0, quando: iso(ora) };
  t.stato = "concluso"; t.escrow = 0;
}

// --- formato a punteggio: ognuno gioca gli stessi enigmi nel proprio tempo, entro t.fine
function statoEnigma(t, uid, i, ora) {
  const g = t.giocatori[uid], s = g.enigmi[i];
  if (s && !s.finito && ora - s.inizio >= C.SECONDI_ENIGMA * 1000) { s.finito = true; s.scaduto = true; s.secondi = C.SECONDI_ENIGMA; }
  return s;
}
function statPunteggio(t, uid) {
  let punti = 0, risolti = 0, tempo = 0;
  for (const s of t.giocatori[uid].enigmi) if (s) { punti += s.punti || 0; if (s.risolto) risolti++; tempo += s.secondi || 0; }
  return { punti, risolti, tempo };
}
function avanzaPunteggio(t, ora) {
  if (t.stato !== "in_corso") return;
  let tuttiFiniti = true;
  for (const g of t.iscritti) {
    const gg = t.giocatori[g.id];
    for (let i = 0; i < t.enigmi.length; i++) statoEnigma(t, g.id, i, ora);
    const finiti = gg.uscito || (gg.enigmi.length === t.enigmi.length && gg.enigmi.every((s) => s && s.finito));
    if (!finiti) tuttiFiniti = false;
  }
  if (tuttiFiniti || ora >= Date.parse(t.fine)) {
    for (const g of t.iscritti) for (let i = 0; i < t.enigmi.length; i++) { const s = t.giocatori[g.id].enigmi[i]; if (s && !s.finito) { s.finito = true; s.scaduto = true; s.secondi = Math.min(C.SECONDI_ENIGMA, Math.round((ora - s.inizio) / 1000)); } }
    t.stato = "da_premiare";
  }
}
function vistaGiocatorePunteggio(t, uid, ora) {
  const g = t.giocatori && t.giocatori[uid]; if (!g) return null;
  const enigmi = t.enigmi.map((e, i) => {
    const s = g.enigmi[i];
    if (!s) return { indice: i, stato: "da_aprire" };
    const v = inLingua(e, lgDi(t, uid));
    const out = { indice: i, stato: s.finito ? (s.risolto ? "risolto" : "finito") : "in_corso", indizi: v.indizi.slice(0, s.indizi), tentativi: s.tentativi, punti: s.punti || 0 };
    if (!s.finito) out.secondiRimasti = Math.max(0, C.SECONDI_ENIGMA - Math.floor((ora - s.inizio) / 1000));
    else out.soluzione = v.parola; // la soluzione solo dopo aver finito il proprio enigma
    return out;
  });
  return { enigmi, ...statPunteggio(t, uid), uscito: !!g.uscito };
}
function giusta(e, parola, lingua = "it") {
  const v = inLingua(e, lingua);
  return rispostaEsatta([v.parola, ...(v.forme || [])], parola, v === e ? baseDi(e) : lingua);
}
function mossaPunteggio(t, uid, b, ora) {
  const g = t.giocatori[uid];
  if (g.uscito) return { errore: "Sei uscito da questo torneo.", status: 409 };
  const i = Math.floor(+b.indice);
  if (!(i >= 0 && i < t.enigmi.length)) return { errore: "Enigma non valido.", status: 400 };
  for (let k = 0; k < i; k++) if (!(g.enigmi[k] && statoEnigma(t, uid, k, ora).finito)) return { errore: "Finisci prima gli enigmi precedenti.", status: 409 };
  const e = t.enigmi[i];
  let s = statoEnigma(t, uid, i, ora);
  const azione = String(b.azione || "prova");
  if (!s) { s = g.enigmi[i] = { inizio: ora, indizi: 1, tentativi: 0, finito: false }; if (azione === "apri") return { ok: true }; }
  if (s.finito) return { ok: true, finito: true };
  if (azione === "apri") return { ok: true };
  if (azione === "indizio") { if (s.indizi < Math.min(5, e.indizi.length)) s.indizi++; return { ok: true }; }
  if (azione === "arrenditi") { s.finito = true; s.secondi = Math.round((ora - s.inizio) / 1000); s.punti = 0; return { ok: true }; }
  if (s.tentativi >= 200) return { errore: "Troppi tentativi.", status: 429 };
  const parola = String(b.parola || "").trim();
  if (!parola || parola.length > 64) return {errore: "Inserisci una parola di massimo 64 caratteri.", status: 400};
  s.tentativi++;
  const traccia = {enigma:i, ordine:s.tentativi, parola};
  if (giusta(e, parola, lgDi(t, uid))) {
    s.finito = true; s.risolto = true; s.secondi = Math.max(1, Math.round((ora - s.inizio) / 1000));
    s.punti = s.secondi >= 4 ? C.puntiEnigmaTorneo(true, s.indizi, s.secondi) : 0;
    return { ok: true, giusta: true, traccia };
  }
  return { ok: true, giusta: false, parolaSegreta: e.parola, traccia };
}

// --- formato a eliminazione: sfide 1 contro 1, tabellone tenuto dal server
function nuovaSfida(t, a, b, ora, spareggio = 0, indiceParty) {
  const indice = indiceParty ?? (prendiEnigma(t) ? t.enigmi.length - 1 : -1);
  return { a, b, enigma: indice, inizio: ora, scade: ora + (C.SECONDI_ENIGMA + C.SECONDI_RICONNESSIONE) * 1000, spareggio, g: {}, vincitore: null };
}
function apriTurno(t, coppie, ora) {
  // Nei Party privati ogni tavolo del turno usa la stessa batteria, in ordine ruotato.
  let batteria;
  if (t.serieAttive && t.visibilita === "party") {
    batteria = Array.from({length: regolaSerie(false,coppie.length).limite}, () => {
      prendiEnigma(t); return t.enigmi.length-1;
    });
  }
  t.tabellone.sfide.push(coppie.map((c, i) => {
    if (!c.a || !c.b) return { a: c.a, b: c.b, bye: true, vincitore: c.a || c.b, motivo: "bye" };
    const sequenza = batteria && batteria.map((_,j) => batteria[(i+j)%batteria.length]);
    const s = nuovaSfida(t, c.a, c.b, ora, 0, sequenza?.[0]);
    if (t.serieAttive) s.serie = nuovaSerie(!!t.mondiale, coppie.length);
    if (sequenza) s.serie.sequenza = sequenza;
    if (s.enigma < 0) { s.vincitore = ordineDi(t, c.a) < ordineDi(t, c.b) ? c.a : c.b; s.motivo = "nessun enigma disponibile: passa chi si è iscritto prima"; }
    return s;
  }));
}
const ordineDi = (t, id) => (t.iscritti.find((x) => x.id === id) || { ordine: 1e9 }).ordine;
function decidiSfida(t, s, ora) {
  if (s.vincitore || s.bye) return;
  for (const id of [s.a, s.b]) { const x = s.g[id]; if (x && !x.finito && ora - x.inizio >= C.SECONDI_ENIGMA * 1000) { x.finito = true; x.scaduto = true; x.secondi = C.SECONDI_ENIGMA; } }
  const A = s.g[s.a], B = s.g[s.b];
  const fattoA = A && A.finito, fattoB = B && B.finito;
  const tempoScaduto = ora >= s.scade;
  if (!(fattoA && fattoB) && !tempoScaduto) return;
  // chi non ha aperto l'enigma entro la scadenza perde (abbandono o assenza); se mancano entrambi passa chi si è iscritto prima
  if (!A && !B) { s.vincitore = ordineDi(t, s.a) < ordineDi(t, s.b) ? s.a : s.b; s.motivo = "assenza di entrambi"; return; }
  if (!A || (A.uscito && !(B && B.uscito))) { s.vincitore = s.b; s.motivo = "assenza o abbandono"; return; }
  if (!B || B.uscito) { s.vincitore = s.a; s.motivo = "assenza o abbandono"; return; }
  if (!fattoA) { A.finito = true; A.scaduto = true; } if (!fattoB) { B.finito = true; B.scaduto = true; }
  const valore = (x) => [x.risolto ? 0 : 1, x.risolto ? x.indizi : 9, x.risolto ? x.tentativi : 999, x.risolto ? x.secondi : 9999];
  const va = valore(A), vb = valore(B);
  for (let i = 0; i < 4; i++) if (va[i] !== vb[i]) { s.vincitore = va[i] < vb[i] ? s.a : s.b; s.motivo = ["risolto", "meno indizi", "meno tentativi", "meno tempo"][i]; return; }
  s.pari = true; // pareggio pieno: spareggio o, finiti gli spareggi, chi si è iscritto prima
}
function avanzaEliminazione(t, ora) {
  if (t.stato !== "in_corso") return;
  const tab = t.tabellone, turno = tab.sfide[tab.sfide.length - 1];
  for (let i = 0; i < turno.length; i++) {
    const s = turno[i];
    if (s.bye || s.vincitore) continue;
    if (s.serie && s.inizio > ora && !s.g[s.a]?.uscito && !s.g[s.b]?.uscito) continue;
    decidiSfida(t, s, ora);
    if (s.serie) {
      if (!s.vincitore && !s.pari && !s.g[s.a]?.uscito && !s.g[s.b]?.uscito) continue;
      const prima = ordineDi(t,s.a) < ordineDi(t,s.b) ? s.a : s.b;
      if (s.motivo === "assenza di entrambi") s.vincitore = null;
      const r = chiudiManche(s, ora, C.SECONDI_ENIGMA, prima);
      if (r.vincitore) { s.vincitore = r.vincitore; s.motivo = r.motivo; }
      else turno[i] = {...nuovaSfida(t, s.a, s.b, r.ripresa, 0, s.serie.sequenza?.[s.serie.giocate]), serie: s.serie};
      continue;
    }
    if (s.pari && !s.vincitore) {
      // uno spareggio solo se restano enigmi anche per tutte le sfide dei turni successivi
      if (s.spareggio < C.SPAREGGI_MAX && t.enigmiRiserva.length > turno.length - 1) { const n = nuovaSfida(t, s.a, s.b, ora, s.spareggio + 1); n.precedente = { ...s, g: undefined }; turno[i] = n; }
      else { s.vincitore = ordineDi(t, s.a) < ordineDi(t, s.b) ? s.a : s.b; s.motivo = "pari: passa chi si è iscritto prima"; }
    }
  }
  if (!turno.every((s) => s.vincitore)) return;
  if (turno.length === 1) { t.stato = "da_premiare"; return; }
  const coppie = [];
  for (let i = 0; i < turno.length; i += 2) coppie.push({ a: turno[i].vincitore, b: turno[i + 1].vincitore });
  tab.turno++; apriTurno(t, coppie, ora);
  avanzaEliminazione(t, ora); // i bye del turno nuovo si risolvono subito
}
function classificaEliminazione(t) {
  const tab = t.tabellone, pos = {};
  const finale = tab.sfide[tab.sfide.length - 1][0];
  // posizione = 1 vincitore, 2 finalista, 3 perdenti delle semifinali, 5 dei quarti, 9 degli ottavi...
  for (let r = tab.sfide.length - 1; r >= 0; r--) {
    const quanti = tab.sfide[r].length; // sfide del turno: 1 finale, 2 semifinali...
    for (const s of tab.sfide[r]) {
      if (s.bye) continue;
      const perdente = s.vincitore === s.a ? s.b : s.a;
      if (perdente && pos[perdente] == null) pos[perdente] = quanti + 1;
    }
  }
  pos[finale.vincitore] = 1;
  return t.iscritti.map((g) => ({ id: g.id, nick: g.nick, ordine: g.ordine, posizione: pos[g.id] || t.iscritti.length })).sort((a, b) => a.posizione - b.posizione || a.ordine - b.ordine);
}
function vistaTabellone(t, uid, ora) {
  const nick = (id) => id ? (t.iscritti.find((x) => x.id === id) || {}).nick : null;
  return { turno: t.tabellone.turno, turni: t.tabellone.turni, sfide: t.tabellone.sfide.map((r) => r.map((s) => {
    const out = { a: nick(s.a), b: nick(s.b), vincitore: nick(s.vincitore), motivo: s.motivo || null, bye: !!s.bye, spareggio: s.spareggio || 0 };
    if (s.serie) Object.assign(out, {limite: s.serie.limite, manche: Math.min(s.serie.giocate + (s.vincitore ? 0 : 1), s.serie.limite),
      vinteA: s.serie.a.vinte, vinteB: s.serie.b.vinte, ripresa: iso(s.inizio),
      ...(s.vincitore ? {totaliA:s.serie.a, totaliB:s.serie.b} : {})});
    if ((s.a === uid || s.b === uid) && !s.bye && s.enigma >= 0) {
      if (s.serie) {
        const mio = s.a === uid ? s.serie.a : s.serie.b;
        const avversario = s.a === uid ? s.b : s.a;
        const rimangono = s.serie.limite - s.serie.giocate;
        out.sala = {avversario:nick(avversario), pronto:!!s.serie.presenti?.[uid],
          rivalePronto:!!s.serie.presenti?.[avversario], pausaDopo:s.serie.pausaDopo,
          decisiva:!s.vincitore && mio.vinte + 1 - (s.a === uid ? s.serie.b : s.serie.a).vinte > rimangono - 1};
      }

      const e = inLingua(t.enigmi[s.enigma], lgDi(t, uid)), x = s.g[uid];
      out.mia = { mano:s.enigma, ...(s.serie ? {pausaSecondi:Math.max(0,Math.ceil((s.inizio-ora)/1000))} : {}), scade: iso(s.scade), indizi: x ? e.indizi.slice(0, x.indizi) : [], tentativi: x ? x.tentativi : 0, finito: !!(x && x.finito), risolto: !!(x && x.risolto),
        ...(x && !x.finito ? { secondiRimasti: Math.max(0, C.SECONDI_ENIGMA - Math.floor((ora - x.inizio) / 1000)) } : {}),
        ...(x && x.finito ? { soluzione: e.parola } : {}) };
    }
    return out;
  })) };
}
function mossaEliminazione(t, uid, b, ora) {
  const turno = t.tabellone.sfide[t.tabellone.sfide.length - 1];
  const s = turno.find((x) => !x.bye && !x.vincitore && (x.a === uid || x.b === uid));
  if (!s) return { errore: "Non hai una sfida in corso: aspetta il prossimo turno.", status: 409 };
  if (b.azione === "pronto" && s.serie) {
    s.serie.presenti = {...s.serie.presenti, [uid]:true};
    if (s.serie.giocate === 0 && s.serie.presenti[s.a] && s.serie.presenti[s.b] &&
        !s.g[s.a] && !s.g[s.b]) {
      for (const id of [s.a,s.b]) s.g[id] = {inizio:ora,indizi:1,tentativi:0,finito:false};
      s.scade = ora + C.SECONDI_ENIGMA * 1000;
    }
    return {ok:true};
  }
  if (s.serie && ora < s.inizio) return {errore: "Pausa ufficiale in corso.", status: 409};
  if (s.serie && b.mano != null && b.mano !== s.enigma) return {errore: "L’enigma è cambiato. Aggiorna il tabellone.", status: 409};
  const e = t.enigmi[s.enigma], azione = String(b.azione || "prova");
  let x = s.g[uid];
  if (!x) { if (ora >= s.scade) return { errore: "Tempo scaduto per questa sfida.", status: 409 }; x = s.g[uid] = { inizio: ora, indizi: 1, tentativi: 0, finito: false }; }
  if (x.finito) return { ok: true, finito: true };
  if (ora - x.inizio >= C.SECONDI_ENIGMA * 1000) { x.finito = true; x.scaduto = true; x.secondi = C.SECONDI_ENIGMA; return { ok: true, finito: true }; }
  if (azione === "apri") return { ok: true };
  if (azione === "indizio") { if (x.indizi < Math.min(5, e.indizi.length)) x.indizi++; return { ok: true }; }
  if (azione === "arrenditi") { x.msFine = Math.min(C.SECONDI_ENIGMA*1000, ora-x.inizio); x.finito = true; x.secondi = Math.round((ora - x.inizio) / 1000); return { ok: true }; }
  if (x.tentativi >= 200) return { errore: "Troppi tentativi.", status: 429 };
  const parola = String(b.parola || "").trim();
  if (!parola || parola.length > 64) return {errore: "Inserisci una parola di massimo 64 caratteri.", status: 400};
  x.tentativi++;
  const traccia = {chiave: "cielo-duello:" + t.id + ":" + s.enigma, enigma: s.enigma, ordine: x.tentativi, parola};
  if (giusta(e, parola, lgDi(t, uid))) { x.msFine = Math.min(C.SECONDI_ENIGMA*1000, ora-x.inizio); x.finito = true; x.risolto = true; x.secondi = Math.max(1, Math.round((ora - x.inizio) / 1000)); return { ok: true, giusta: true, traccia }; }
  return { ok: true, giusta: false, parolaSegreta: e.parola, traccia };
}

const chiaveStorico = (id, uid, mano) => "tr-parole:" + uid + ":" + id + ":" + mano;

// Solo nel dettaglio personale. Il distacco è dalla posizione superiore
// (dalla seconda per chi è in testa), anche in presenza di gruppi ex aequo.
function confrontoPunteggio(righe, indice, circuito) {
  const io = righe[indice];
  if (!io || !io.posizione) return;
  const posizione = circuito ? indice + 1 : io.posizione;
  const pari = !circuito && righe.some((g, i) => i !== indice && g.posizione === posizione);
  const out = {posizione, pari};
  const vicino = posizione > 1 ? righe[posizione - 2] : pari ? null : righe[1];
  if (!vicino) return out;
  for (const criterio of ["punti", "risolti", "tempo"]) {
    if (!Number.isFinite(io[criterio]) || !Number.isFinite(vicino[criterio])) return out;
    const distacco = Math.abs(io[criterio] - vicino[criterio]);
    if (distacco) return {...out, criterio, distacco};
  }
  return circuito ? {...out, criterio: "ordine"} : out;
}

// Il ticket è unico anche quando la posizione è condivisa. Conta l'ordine
// solo se più partecipanti idonei si contendono davvero quel ticket.
function spareggioTicket(veri, uid) {
  const primo = veri[0];
  return primo?.punti > 0 && veri[1]?.posizione === primo.posizione &&
    veri.some(g => g.id === uid && g.posizione === primo.posizione);
}

function massimoPunteggio(t, uid, ora, punti) {
  const g = t.giocatori[uid];
  if (g.uscito) return;
  let extra = 0, necessari = 0;
  for (let i = 0; i < t.enigmi.length; i++) {
    const s = g.enigmi[i];
    if (s?.finito || s?.tentativi >= 200) continue;
    const trascorsi = s ? ora - s.inizio : 0;
    if (trascorsi >= C.SECONDI_ENIGMA * 1000) continue;
    necessari += Math.max(0, 4000 - trascorsi);
    extra += C.puntiEnigmaTorneo(true, s?.indizi || 1, Math.max(4, Math.round(trascorsi / 1000)));
  }
  // Nessuna promessa se il tempo globale non basta per tutte le mani.
  if (extra && Date.parse(t.fine) - ora > necessari) return punti + extra;
}

function proiezionePunteggio(t, uid, ora) {
  // Fotografia se il torneo finisse adesso, incluso il tempo delle mani aperte.
  // Non si modifica il torneo e non si restituiscono le righe degli avversari.
  const righe = C.classificaPunteggio(t.iscritti.map(({id, ordine}) => {
    const s = statPunteggio(t, id);
    for (const e of t.giocatori[id].enigmi) if (e && !e.finito) {
      s.tempo += Math.min(C.SECONDI_ENIGMA, Math.round((ora - e.inizio) / 1000)) - (e.secondi || 0);
    }
    return {id, ordine, ...s};
  }));
  const indice = righe.findIndex(g => g.id === uid);
  const out = confrontoPunteggio(righe, indice, t.finaleCircuito);
  const massimo = massimoPunteggio(t, uid, ora, righe[indice].punti);
  if (massimo != null) out.massimo = massimo;
  const veri = classificaSenzaRivali(t, righe);
  if (t.finaleCircuito) {
    const posto = veri.filter(g => g.risolti).slice(0, 3).findIndex(g => g.id === uid);
    if (posto >= 0) out.giorni = [30, 7, 3][posto];
    if (posto === 0) out.ticket = "mondiale";
  } else if (t.qualificazione) {
    if (spareggioTicket(veri, uid)) out.criterio = "ordine";
    if (veri.find(g => g.punti > 0)?.id === uid) out.ticket = "weekend";
  } else if (t.visibilita === "pubblico" && t.escrow > 0) {
    const premi = C.premiEffettivi(t.formato, t.capienza, t.iscritti.length, C.montepremiDa(t.escrow));
    out.monete = C.distribuisciPremi(veri, premi)[uid] || 0;
  }
  return out;
}

async function vistaPersonale(st, t, uid, ora, conSerie = false) {
  const vista = vistaTorneo(t, uid, ora);
  if (vista.mio && t.stato === "in_corso" && ora < Date.parse(t.fine)) {
    vista.mio.proiezione = proiezionePunteggio(t, uid, ora);
  } else if (vista.mio && t.stato === "concluso" && t.risultato?.classifica) {
    const nick = t.iscritti.find(g => g.id === uid).nick;
    const righe = t.risultato.classifica;
    vista.mio.confronto = confrontoPunteggio(righe, righe.findIndex(g => g.nick === nick), t.finaleCircuito);
    if (t.qualificazione && vista.mio.confronto?.pari) {
      const ids = new Map(t.iscritti.map(g => [g.nick, g.id]));
      const veri = classificaSenzaRivali(t, righe.map(g => ({...g, id: ids.get(g.nick)})));
      if (spareggioTicket(veri, uid)) vista.mio.confronto.criterio = "ordine";
    }
  }
  const mani = vista.mio?.enigmi ?? (vista.tabellone?.sfide.flat() ?? []).map(s => s.mia).filter(Boolean);
  if (conSerie && vista.tabellone) {
    vista.mancheConcluse = [];
    for (const [turno, sfide] of t.tabellone.sfide.entries()) {
      for (const sfida of sfide) {
        if (sfida.a !== uid && sfida.b !== uid) continue;
        for (const [manche, m] of (sfida.serie?.storia || []).entries()) {
          const tentativi = m.tentativi[sfida.a === uid ? 0 : 1];
          if (!tentativi) continue;
          const personale = {turno:turno+1, manche:manche+1, mano:m.enigma, tentativi};
          vista.mancheConcluse.push(personale);
          mani.push(personale);
        }
      }
    }
  }
  await Promise.all(mani.filter(m => m.tentativi > 0).map(async m => {
    const indice = m.indice ?? m.mano;
    const storico = await st.get(chiaveStorico(t.id, uid, indice)) || [];
    // I vecchi duelli pubblici conservavano già le parole nella diretta.
    if (t.formato === "eliminazione" && t.visibilita === "pubblico" && storico.length < m.tentativi) {
      const note = new Set(storico.map(x => x.ordine));
      const diretta = await st.get("cielo-duello:" + t.id + ":" + indice) || [];
      for (const x of diretta) if (x.uid === uid && !note.has(x.ordine))
        storico.push({ordine:x.ordine, parola:x.parola, affinita:x.affinita});
      storico.sort((a,b) => a.ordine - b.ordine);
    }
    m.storico = storico;
  }));
  return vista;
}

export async function torneoStato(cx, b) {
  const { st, uid, ora } = cx;
  const t0 = await trovaTorneo(st, b);
  if (!t0) return no("Torneo non trovato.", 404);
  await avanza(cx, t0.id);
  let t = await st.get(TK(t0.id));
  // la lingua del giocatore si ricorda nel torneo (indizi e risposte nella sua lingua)
  if (b.lingua && t.iscritti.some((x) => x.id === uid) && lgDi(t, uid) !== cambiaLingua(t, uid, b.lingua))
    t = await st.transaction(async (txn) => { const x = await txn.get(TK(t0.id)); segnaLingua(x, uid, cambiaLingua(x, uid, b.lingua)); await txn.put(TK(t0.id), x); return x; });
  if (t.visibilita === "party" && t.creatore !== uid && !t.iscritti.some((x) => x.id === uid) && String(b.codice || "").toUpperCase() !== t.codice) return no("Torneo privato.", 403);
  return J({ torneo: await vistaPersonale(st, t, uid, ora, b.storicoSerie === true), regole: await regoleTorneo(st) });
}
export async function torneoMossa(cx, b) {
  const { st, uid, ora } = cx;
  const id = String(b.id || "").replace(/[^\w]/g, "").slice(0, 40);
  const invio = b.invio;
  if (invio != null && (typeof invio !== "string" || !/^[a-zA-Z0-9-]{12,64}$/.test(invio)))
    return no("Identificativo del tentativo non valido.");
  const k = invio ? "tr-invio:"+uid+":"+id+":"+invio : null;
  const parola = String(b.parola || "").trim();
  const firma = JSON.stringify([b.azione,b.indice,b.mano,parola]);
  await avanza(cx, id);
  // L'asset del modello può richiedere I/O: caricalo prima della transazione.
  // La transazione conferma che la mossa si riferisca ancora allo stesso enigma.
  let bersaglio, percentuale;
  if ((b.azione || "prova") === "prova" && parola && parola.length <= 64 && !(k && await st.get(k))) {
    const t = await st.get(TK(id));
    if (t?.stato === "in_corso" && t.iscritti.some(g => g.id === uid)) {
      const indice = t.formato === "punteggio" ? Number(b.indice)
        : t.tabellone.sfide.at(-1).find(s => !s.bye && !s.vincitore && (s.a === uid || s.b === uid))?.enigma;
      const e = t.enigmi[indice], lg = cambiaLingua(t, uid, b.lingua), v = e && inLingua(e, lg);
      if (e && !giusta(e, parola, lg)) {
        bersaglio = e.parola;
        try {
          // nelle altre lingue il caldo/freddo viene dal motore di quella lingua (eco/motore_lingue.js)
          const lm = v !== e ? lg : baseDi(e);
          percentuale = await percentualeTesto(cx.env, lm, e.id, parola, async (pn) => {
            // parola nuova di Mira non giudicata per questo enigma (es. «rucola»): conta come il suo equivalente
            const pb = await parolaNuovaMira(cx.env, lm, e.id, pn) || pn;
            const base = lm !== "it" ? await percentualeLingua(cx.env, lm, v.parola, pb)
              : await percentualeTorneo(cx.env, v.parola, pb, {obbligatoria: !!taraturaPrivata(cx.env)});
            // punteggi di Mira, stessa regola in tutte le lingue (eco/affinita_mira.js)
            return percentualeConMira(cx.env, lm, e.id, pb, base);
          }, (p) => giusta(e, p, lg));
        } catch { return no("Percentuale temporaneamente indisponibile. Riprova.", 503); }
      }
    }
  }
  if (!["prova","pronto","arrenditi","apri","indizio"].includes(b.azione || "prova")) return no("Mossa non valida.");
  const r = await st.transaction(async (txn) => {
    const t = await txn.get(TK(id));
    if (!t) return { errore: "Torneo non trovato.", status: 404 };
    if (!t.iscritti.some((x) => x.id === uid)) return { errore: "Non sei iscritto a questo torneo.", status: 403 };
    const ricevuta = k && await txn.get(k);
    if (ricevuta) return ricevuta.firma === firma ? ricevuta.esito : {errore:"Invio già usato per un’altra mossa.",status:409};
    if (t.stato !== "in_corso") return { errore: t.stato === "iscrizioni" ? "Il torneo non è ancora iniziato." : "Il torneo è finito.", status: 409 };
    segnaLingua(t, uid, b.lingua && cambiaLingua(t, uid, b.lingua));
    const esito = t.formato === "punteggio" ? mossaPunteggio(t, uid, b, ora) : mossaEliminazione(t, uid, b, ora);
    if (esito.errore) return esito;
    if (esito.traccia) {
      if (!esito.giusta && esito.parolaSegreta !== bersaglio)
        return {errore:"L’enigma è cambiato. Aggiorna il torneo.",status:409};
      const {chiave, enigma, ordine, parola} = esito.traccia;
      esito.percentuale = esito.giusta ? 100 : percentuale;
      const tentativo = {ordine, parola, affinita:esito.percentuale};
      const storico = chiaveStorico(id, uid, enigma);
      await txn.put(storico, [...(await txn.get(storico) || []), tentativo]);
      if (chiave && t.visibilita === "pubblico")
        await txn.put(chiave, [...(await txn.get(chiave) || []), {uid, ...tentativo}]);
      delete esito.traccia;
      delete esito.parolaSegreta;
    }
    if (k) await txn.put(k,{firma,esito});
    await txn.put(TK(id), t);
    return esito;
  });
  if (r.errore) return no(r.errore, r.status || 409);
  // Compatibilità con ricevute salvate prima dello storico personale.
  const { parolaSegreta, traccia, ...esito } = r;
  if (parolaSegreta) esito.percentuale = await percentualeTorneo(cx.env, parolaSegreta, parola.toLowerCase());
  if (esito.giusta) esito.percentuale = 100;
  await avanza(cx, id);
  const t = await st.get(TK(id));
  return J({ ...esito, torneo: await vistaPersonale(st, t, uid, ora) });
}
// Abbandono volontario: si resta in classifica con quanto fatto, la quota non torna
// «Nascondi» dalla propria lista un torneo annullato o concluso: vale solo per chi lo chiede, il torneo e gli altri giocatori non cambiano.
export async function torneoNascondi(cx, b) {
  const { st, uid } = cx;
  const id = String(b.id || "").replace(/[^\w]/g, "").slice(0, 40);
  const t = await st.get(TK(id));
  if (!t) return no("Torneo non trovato.", 404);
  if (t.stato !== "annullato" && t.stato !== "concluso") return no("Si possono togliere solo tornei annullati o finiti.", 409);
  await st.put("trh:" + uid + ":" + id, 1);
  await st.delete("trm:" + uid + ":" + id);
  return J({ ok: true });
}

export async function torneoEsci(cx, b) {
  const { st, uid, ora } = cx;
  const id = String(b.id || "").replace(/[^\w]/g, "").slice(0, 40);
  await avanza(cx,id);
  const t0 = await st.get(TK(id));
  if (!t0) return no("Torneo non trovato.", 404);
  if (t0.stato === "iscrizioni") {
    // prima dell'inizio: si esce e la quota torna (stessa chiave unica: un solo rimborso)
    const r = await st.transaction(async (txn) => {
      const t = await txn.get(TK(id));
      const g = t.iscritti.find((x) => x.id === uid);
      if (!g) return { ok: true, gia: true };
      if (t.stato !== "iscrizioni") return { errore: "Il torneo è già iniziato.", status: 409 };
      if (t.quota > 0) { await L.muoviTxn(txn, uid, { chiave: "rq:" + uid + ":" + id + ":" + (g.volta || 1), tipo: "torneo-rimborso", monete: t.quota, rif: id, nota: "uscito prima dell'inizio" }, ora); t.escrow -= t.quota; }
      if (t.qualificazione) await rimborsaQualificazione(txn,t,g,ora);
      if (t.finaleCircuito || t.mondiale) await restituisciTicket(txn, g);
      t.iscritti = t.iscritti.filter((x) => x.id !== uid).map((x, i) => ({ ...x, ordine: i + 1 }));
      t.eventi.push({ t: iso(ora), cosa: "@" + cx.nick + " esce prima dell'inizio" });
      await txn.put(TK(id), t);
      return { ok: true };
    });
    if (r.errore) return no(r.errore, r.status);
    return J({ ok: true, rimborsato: t0.quota > 0, saldo: L.vista(await L.leggi(st, uid)) });
  }
  const r = await st.transaction(async (txn) => {
    const t = await txn.get(TK(id));
    if (t.stato !== "in_corso" || !t.iscritti.some((x) => x.id === uid)) return { ok: true };
    if (t.formato === "punteggio") t.giocatori[uid].uscito = true;
    else { const turno = t.tabellone.sfide[t.tabellone.sfide.length - 1]; for (const s of turno) if (!s.vincitore && (s.a === uid || s.b === uid)) { s.g[uid] = { ...(s.g[uid] || { inizio: ora, indizi: 1, tentativi: 0 }), finito: true, uscito: true }; } }
    t.eventi.push({ t: iso(ora), cosa: "@" + cx.nick + " abbandona" });
    await txn.put(TK(id), t);
    return { ok: true };
  });
  await avanza(cx, id);
  return J(r);
}
export async function torneoRisultato(cx, b) {
  const { st, uid, ora } = cx;
  const id = String(b.id || "").replace(/[^\w]/g, "").slice(0, 40);
  await avanza(cx, id);
  const t = await st.get(TK(id));
  if (!t) return no("Torneo non trovato.", 404);
  if (t.visibilita === "party" && t.creatore !== uid && !t.iscritti.some((x) => x.id === uid)) return no("Torneo privato.", 403);
  if (t.stato !== "concluso" && t.stato !== "annullato") return J({ concluso: false, stato: t.stato, torneo: vistaTorneo(t, uid, ora) });
  const torneo = vistaTorneo(t, uid, ora);
  return J({ concluso: true, stato: t.stato, risultato: torneo.risultato || null, annullato: t.annullato || null, torneo });
}
export async function torneoAnnulla(cx, b) {
  const id = String(b.id || "").replace(/[^\w]/g, "").slice(0, 40);
  const r = await annullaTorneo(cx, id, cx.uid, String(b.motivo || "annullato dal creatore").slice(0, 200), false);
  if (r.errore) return no(r.errore, r.status);
  return J({ ok: true, gia: !!r.gia, saldo: L.vista(await L.leggi(cx.st, cx.uid)) });
}

// Sveglia del Durable Object: finché ci sono tornei attivi passa ogni 30 secondi a chiudere turni scaduti
export async function programmaSveglia(cx) {
  if (!cx.st.getAlarm) return;
  if ((await attivi(cx.st)).length && !(await cx.st.getAlarm())) await cx.st.setAlarm(cx.ora + 30000);
}
export async function sveglia(cx) {
  await avanzaTutti(cx);
  if ((await attivi(cx.st)).length) await cx.st.setAlarm(cx.ora + 30000);
}

// ================= ADMIN =================
export async function adminEconomia(cx, b) {
  const { st, ora } = cx;
  const cfg = await config(st);
  if (b.scritture != null) {
    const vuole = !!b.scritture;
    if (vuole && b.conferma !== "ATTIVA") return no("Per attivare scrivi conferma: «ATTIVA». Fallo solo dopo la verifica completa.");
    cfg.scritture = vuole;
    cfg.audit = [...(cfg.audit || []), { t: iso(ora), chi: cx.nick || "admin", scritture: vuole, nota: String(b.nota || "").slice(0, 200) }].slice(-50);
    await st.transaction(tx=>salvaRegole(tx,"cfg:eco", cfg,'economia',{scritture:false}));
  }
  let giocatore = null;
  if (b.nick) {
    const id = await st.get("n:" + String(b.nick).trim().toLowerCase().replace(/^@/, ""));
    if (id) giocatore = { nick: b.nick, saldo: L.vista(await L.leggi(st, id)), anteprima: await L.anteprimaMigrazione(st, id), cronologia: await L.cronologia(st, id, 100) };
  }
  const tornei = [];
  for (const id of await attivi(st)) { const t = await st.get(TK(id)); if (t) tornei.push({ id, formato: t.formato, visibilita: t.visibilita, stato: t.stato, iscritti: t.iscritti.length, capienza: t.capienza, escrow: t.escrow, creatore: t.creatoreNick }); }
  return J({ scritture: cfg.scritture, audit: cfg.audit || [], versione: C.ECO_VERSIONE, tornei, giocatore });
}

// ================= MOVIMENTI DELL'APP (oltre a partite, espansioni e tornei) =================
const giornoRoma = (ora) => new Date(ora).toLocaleDateString("sv-SE", { timeZone: "Europe/Rome" });
// Giorno di calendario prima di «g» (AAAA-MM-GG). Non si toglie 24 h dall'ora: il giorno dopo il passaggio
// all'ora legale, tra mezzanotte e l'una, «adesso − 24 h» cade due giorni prima e la serie ripartiva da 10.
export const giornoPrima = (g) => new Date(Date.parse(g + "T12:00:00Z") - 86400000).toISOString().slice(0, 10);
// Il saldo sul server nasce qui (dopo che l'app ha salvato i progressi): da quel momento il telefono manda i movimenti.
export async function economiaAvvia(cx) {
  const { st, uid, ora } = cx;
  if (!(await scrittureAttive(st))) return J({ attivo: false, saldo: null });
  const eco = await st.transaction((txn) => L.assicuraTxn(txn, uid, ora));
  return J({ attivo: true, saldo: L.vista(eco) });
}
export async function movimento(cx, b) {
  const { st, uid, ora } = cx;
  if (!(await scrittureAttive(st))) return no(SPENTE, 503, { attivo: false });
  const voce = String(b.voce || "").slice(0, 40), chiave = String(b.chiave || "").replace(/[^\w.:-]/g, "").slice(0, 80);
  const rif = String(b.rif == null ? "" : b.rif).replace(/[^\w.:-]/g, "").slice(0, 60);
  if (chiave.length < 8) return no("Movimento senza identificativo.");
  const giorno = giornoRoma(ora);
  // ---- spese: il telefono indica quanto, il server controlla solo che il saldo basti
  if (voce.startsWith("spesa:")) {
    const n = Math.floor(+b.monete || 0);
    if (!(n >= 1 && n <= C.SPESA_MAX)) return no("Importo non valido.");
    const listino = prezzoSpesa(await st.get("cfg:listino"), voce.slice(6));
    if (listino != null && n !== listino) return no("Prezzo non aggiornato: riapri il negozio.", 409);
    const r = await L.muovi(st, uid, { chiave: "mv:" + uid + ":" + chiave, tipo: voce, monete: -n, rif }, ora);
    if (!r.ok) return no(r.errore, 402, { saldo: r.saldo });
    return J({ ok: true, duplicato: r.duplicato, monete: -n, saldo: L.vista(r.eco) });
  }
  let regola = regolaVoce(await st.get("cfg:listino"), voce, C.VOCI[voce]);
  if (!regola) return no("Voce sconosciuta.", 400);
  if (voce === "video" || voce === "video-daily") {
    // video con premio: monete e tetto li decide l'admin (pannello «Pubblicità»)
    const pub = regolePubblicita(await st.get("cfg:pubblicita"));
    if (!pub.guadagni || !pub.video || voce === "video-daily" && !pub.premioDoppioDaily) return J({ ok: true, monete: 0, motivo: "video spenti", saldo: L.vista(await st.get("eco:" + uid)) });
    if (voce === "video") regola = { ...regola, monete: pub.videoMonete, volteGiorno: pub.videoAlGiorno };
  }
  return st.transaction(async (txn) => {
    const ck = "mv:" + uid + ":" + chiave;
    if (await txn.get("lk:" + ck)) { const eco = await txn.get("eco:" + uid); return J({ ok: true, duplicato: true, saldo: L.vista(eco) }); }
    const gk = "vg:" + giorno + ":" + uid, g = (await txn.get(gk)) || { tot: 0 };
    const vg = g[voce] || { n: 0, m: 0 };
    let monete = 0;
    if (regola.unaVolta && (await txn.get("vu:" + uid + ":" + voce))) return J({ ok: true, monete: 0, motivo: "già ricevuto", saldo: L.vista(await txn.get("eco:" + uid)) });
    if (regola.perChiave) {
      if (!rif) return J({ errore: "Manca il riferimento." }, 400);
      if (await txn.get("vc:" + uid + ":" + voce + ":" + rif)) return J({ ok: true, monete: 0, motivo: "già ricevuto", saldo: L.vista(await txn.get("eco:" + uid)) });
    }
    if (regola.volteGiorno && vg.n >= regola.volteGiorno) monete = 0;
    else if (regola.tipo === "fisso") monete = regola.monete;
    else if (regola.tipo === "tetto") monete = Math.max(0, Math.min(regola.max, Math.floor(+b.monete || 0)));
    else if (regola.tipo === "accesso") {
      const a = (await txn.get("acc:" + uid)) || { ultimo: "", serie: 0 };
      if (a.ultimo === giorno) monete = 0;
      else {
        const ieri = giornoPrima(giorno);
        a.serie = a.ultimo === ieri ? (a.serie % 7) + 1 : 1; a.ultimo = giorno;
        await txn.put("acc:" + uid, a);
        monete = C.PREMI_ACCESSO[a.serie - 1];
      }
    }
    if (regola.giornoMax) monete = Math.min(monete, Math.max(0, regola.giornoMax - vg.m));
    monete = Math.min(monete, Math.max(0, C.TETTO_GUADAGNI_GIORNO - g.tot));
    const r = await L.muoviTxn(txn, uid, { chiave: ck, tipo: voce, monete, rif }, ora);
    // Al limite del portafoglio il registro può aver accreditato meno.
    // Le occasioni consumate contano comunque, le monete solo se entrate.
    vg.n++; vg.m += r.voce.monete; g[voce] = vg; g.tot += r.voce.monete;
    await txn.put(gk, g);
    if (regola.unaVolta) await txn.put("vu:" + uid + ":" + voce, 1);
    if (regola.perChiave) await txn.put("vc:" + uid + ":" + voce + ":" + rif, 1);
    return J({ ok: true, duplicato: false, monete: r.voce.monete, saldo: L.vista(r.eco) });
  });
}
// Ruota e forziere: il premio lo estrae il server. Gettoni, scudi e oggetti restano sul telefono (non sono monete).
export async function ruotaGira(cx, b) {
  const { st, uid, ora } = cx;
  // Il campo separato impedisce che un server precedente interpreti la
  // verifica come un nuovo giro. Non effettuare estrazioni in recupero.
  const verifica = Object.hasOwn(b, "verificaChiave");
  if (!(await scrittureAttive(st))) return no(SPENTE, 503, { attivo: false });
  const chiave = verifica ? b.verificaChiave : String(b.chiave || "").replace(/[^\w.:-]/g, "").slice(0, 80);
  if (typeof chiave !== "string" || !/^[\w.:-]{8,80}$/.test(chiave)) return no("Giro senza identificativo.");
  const gratis = !!b.gratis, giorno = giornoRoma(ora);
  return st.transaction(async (txn) => {
    const fatto = await txn.get("rg:" + uid + ":" + chiave);
    if (fatto) return J({ ok: true, duplicato: true, ...fatto, saldo: L.vista(await txn.get("eco:" + uid)) });
    // Se la verifica supera la richiesta in volo, annullarla atomicamente
    // prima di confermare l'assenza. Una lista per account, massimo 64 chiavi
    // nelle ultime 24 ore. Non scartare gli annullamenti ancora efficaci.
    const k = "rga:" + uid;
    const annullati = ((await txn.get(k)) || []).filter(r => r.fino > ora);
    const annullato = annullati.some(r => r.chiave === chiave);
    if (verifica) {
      if (!annullato) {
        if (annullati.length >= 64) return no("Riprova tra poco.", 429);
        await txn.put(k, [...annullati, { chiave, fino: ora + 86400000 }]);
      }
      return J({ assente: true });
    }
    if (annullato) return no("Giro annullato.", 409);
    if (gratis) {
      if ((await txn.get("rgg:" + uid)) === giorno) return J({ errore: "Il giro gratis di oggi l'hai già fatto." }, 409);
      await txn.put("rgg:" + uid, giorno);
    } else {
      const gk = "rgp:" + uid + ":" + giorno, giri = (await txn.get(gk)) || 0;
      if (giri >= C.RUOTA_GIRI_PAGATI_GIORNO) return J({ errore: "Per oggi hai fatto tutti i " + C.RUOTA_GIRI_PAGATI_GIORNO + " giri. La ruota torna domani.", codice: "tetto" }, 429);
      const m = await L.muoviTxn(txn, uid, { chiave: "ruota-costo:" + uid + ":" + chiave, tipo: "spesa:ruota", monete: -C.COSTO_RUOTA }, ora);
      if (!m.ok) return J({ errore: m.errore, saldo: m.saldo }, 402);
      await txn.put(gk, giri + 1);
    }
    const i = C.estrai(C.RUOTA, crypto.getRandomValues(new Uint32Array(1))[0] / 4294967296), p = C.RUOTA[i];
    let monete = p.monete || 0;
    if (p.oggetto && b.possiede && Array.isArray(b.possiede) && b.possiede.includes(p.oggetto)) monete = p.oppureMonete;
    let eco = await txn.get("eco:" + uid);
    if (monete) eco = (await L.muoviTxn(txn, uid, { chiave: "ruota:" + uid + ":" + chiave, tipo: "ruota", monete, rif: p.nome }, ora)).eco;
    const esito = { indice: i, premio: p.nome, monete, gettoni: p.gettoni || 0, scudi: p.scudi || 0, oggetto: monete ? "" : p.oggetto || "" };
    await txn.put("rg:" + uid + ":" + chiave, esito);
    return J({ ok: true, duplicato: false, ...esito, saldo: L.vista(eco) });
  });
}
export async function forziereApri(cx) {
  const { st, uid, ora } = cx;
  if (!(await scrittureAttive(st))) return no(SPENTE, 503, { attivo: false });
  const giorno = giornoRoma(ora);
  return st.transaction(async (txn) => {
    const fk = "fz:" + uid + ":" + giorno, fatto = await txn.get(fk);
    if (fatto) return J({ ok: true, duplicato: true, ...fatto, saldo: L.vista(await txn.get("eco:" + uid)) });
    const i = C.estrai(C.FORZIERE, crypto.getRandomValues(new Uint32Array(1))[0] / 4294967296), p = C.FORZIERE[i];
    let eco = await L.assicuraTxn(txn, uid, ora);
    if (p.monete) eco = (await L.muoviTxn(txn, uid, { chiave: "forziere:" + uid + ":" + giorno, tipo: "forziere", monete: p.monete }, ora)).eco;
    const esito = { indice: i, premio: p.nome, monete: p.monete || 0, gettoni: p.gettoni || 0, scudi: p.scudi || 0 };
    await txn.put(fk, esito);
    return J({ ok: true, duplicato: false, ...esito, saldo: L.vista(eco) });
  });
}

// ================= PARLARE CON MIRA (pass di stagione + messaggi o tempo) =================
async function statoAethra(rd, uid, ora) {
  const a = (await rd.get("ae:" + uid)) || { pass: 0, crediti: 0, finoA: 0 };
  const s = C.stagioneDi(ora);
  const plus = await statoPlus(rd, uid, ora);
  return { a, plus, stagione: s.n, passAttivo: a.pass === s.n, fineStagione: s.fine, tempoAttivo: a.finoA > ora };
}
const tettoAethra = x => x.plus ? C.AETHRA_PLUS_TETTO_GIORNO : C.AETHRA_TETTO_GIORNO;
const chiaveGiornoAethra = (uid, ora) => "aeg:" + giornoRoma(ora) + ":" + uid;

function vistaAethra(x, oggi = 0) {
  const tettoGiorno = tettoAethra(x);
  return { stagione: x.stagione, passAttivo: x.passAttivo, fineStagione: new Date(x.fineStagione).toISOString(), crediti: x.a.crediti,
    senzaLimitiFino: x.tempoAttivo ? iso(x.a.finoA) : null,
    inclusoInPlus: !!x.plus, plusFino: x.plus ? iso(x.plus.scade) : null,
    puoParlare: !!x.plus || x.passAttivo && (x.tempoAttivo || x.a.crediti > 0),
    oggi, tettoGiorno, rimastiOggi: Math.max(0, tettoGiorno - oggi) };
}
// Come l'admin ha impostato Mira per i giocatori (chat e «Monete e Plus»: spenta | monete | soldi)
export async function modiSurrexi(cx) {
  const j = cx.rac ? await cx.rac("surrexi-giocatori-stato").catch(() => ({})) : {};
  const s = (j && j.servizi) || {};
  const m = (v) => C.MODI_SURREXI.includes(v) ? v : "spenta";
  return { chat: m(s.chat), plus: m(s.plus), soldiPronti: pagamentiConfigurati(cx.env) && await pagamentiAttivi(cx.st) };
}
// offerta Mira → prodotto App Store (per comprarla con soldi veri)
const PRODOTTI_SURREXI = Object.fromEntries(Object.entries(C.PRODOTTI_APPSTORE).filter(([, p]) => p.aethra).map(([id, p]) => [p.aethra, id]));
export async function aethraStato(cx, soloLettura = false) {
  const { st, uid, ora } = cx;
  if (!soloLettura) await aggiornaPlus(cx);
  const x = await statoAethra(st, uid, ora);
  const oggi = (await st.get(chiaveGiornoAethra(uid, ora))) || 0;
  return J({ ...vistaAethra(x, oggi), offerte: C.AETHRA_OFFERTE, prodottiApple: PRODOTTI_SURREXI, plusMonete: C.PLUS_MONETE, plusConMonete: !!(x.plus && x.plus.monete),
    modi: await modiSurrexi(cx), scritture: await scrittureAttive(st), saldo: L.vista(await L.leggi(st, uid)) });
}
// Allusive Plus pagato con le monete: solo se l'admin ha messo «Monete e Plus» su «monete».
// Si somma ai giorni già pagati; non tocca un abbonamento App Store.
export async function plusAcquista(cx, b) {
  const { st, uid, ora } = cx;
  const modi = await modiSurrexi(cx);
  if (modi.plus === "spenta") return J({ errore: C.VIAGGIO_SURREXI, viaggio: true }, 503);
  if (modi.plus !== "monete") return J({ errore: "Allusive Plus ora si attiva dall'App Store, non con le monete." }, 409);
  if (!(await scrittureAttive(st))) return no(SPENTE, 503, { attivo: false });
  const chiave = String(b.chiave || "").replace(/[^\w.:-]/g, "").slice(0, 80);
  if (chiave.length < 8) return no("Acquisto senza identificativo.");
  const o = C.PLUS_MONETE;
  return st.transaction(async (txn) => {
    if (await txn.get("lk:plusm:" + uid + ":" + chiave)) return J({ ok: true, duplicato: true, saldo: L.vista(await txn.get("eco:" + uid)) });
    const m = await L.muoviTxn(txn, uid, { chiave: "plusm:" + uid + ":" + chiave, tipo: "plus-monete", monete: -o.monete, rif: "plus", nota: o.nome }, ora);
    if (!m.ok) return J({ errore: m.errore, saldo: m.saldo }, 402);
    const k = chiavePlusMonete(uid), p = (await txn.get(k)) || { scade: 0 };
    p.scade = Math.max(p.scade || 0, ora) + o.giorni * 86400000;
    await txn.put(k, p);
    return J({ ok: true, plusFino: iso(p.scade), saldo: L.vista(m.eco) });
  });
}
function applicaOfferta(a, o, x, ora) {
  if (o.tipo === "pass") { a.pass = x.stagione; a.crediti += o.crediti || 0; }
  if (o.tipo === "crediti") a.crediti += o.crediti;
  if (o.tipo === "tempo") a.finoA = Math.max(a.finoA || 0, ora) + o.giorni * 86400000;
}
export async function aethraAcquista(cx, b) {
  const { st, uid, ora } = cx;
  await aggiornaPlus(cx);
  const id = String(b.offerta || ""), o = C.AETHRA_OFFERTE[id];
  if (!o) return no("Offerta non valida.");
  const modi = await modiSurrexi(cx);
  if (modi.chat === "spenta") return J({ errore: C.VIAGGIO_SURREXI, viaggio: true }, 503);
  if (modi.chat !== "monete") return J({ errore: "Ora i messaggi con Mira si comprano dall'App Store, non con le monete." }, 409);
  if (!(await scrittureAttive(st))) return no(SPENTE, 503, { attivo: false });
  const chiave = String(b.chiave || "").replace(/[^\w.:-]/g, "").slice(0, 80);
  if (chiave.length < 8) return no("Acquisto senza identificativo.");
  return st.transaction(async (txn) => {
    const x = await statoAethra(txn, uid, ora);
    if (await txn.get("lk:aeacq:" + uid + ":" + chiave)) return J({ ok: true, duplicato: true, ...vistaAethra(x), saldo: L.vista(await txn.get("eco:" + uid)) });
    if (x.plus) return J({ errore: "Mira è già inclusa nel tuo Allusive Plus." }, 409);
    if (o.tipo === "pass" && x.passAttivo) return J({ errore: "Hai già il pass di questa stagione." }, 409);
    if (o.tipo !== "pass" && !x.passAttivo) return J({ errore: "Prima serve il pass Mira di questa stagione." }, 409);
    const m = await L.muoviTxn(txn, uid, { chiave: "aeacq:" + uid + ":" + chiave, tipo: "aethra:" + id, monete: -o.monete, rif: id, nota: o.nome }, ora);
    if (!m.ok) return J({ errore: m.errore, saldo: m.saldo }, 402);
    applicaOfferta(x.a, o, x, ora);
    await txn.put("ae:" + uid, x.a);
    return J({ ok: true, ...vistaAethra({ ...x, passAttivo: x.a.pass === x.stagione, tempoAttivo: x.a.finoA > ora }), saldo: L.vista(m.eco) });
  });
}
// Prima di ogni messaggio: controlla e prenota (un credito se non c'è il tempo illimitato). Se Mira non risponde, si restituisce.
export async function aethraConsuma(cx, b) {
  const { st, uid, ora } = cx;
  const chiave = String(b.chiave || "").replace(/[^\w.:-]/g, "").slice(0, 80);
  if (chiave.length < 8) return no("Messaggio senza identificativo.");
  await aggiornaPlus(cx);
  return st.transaction(async (txn) => {
    const x = await statoAethra(txn, uid, ora), gk = chiaveGiornoAethra(uid, ora), oggi = (await txn.get(gk)) || 0;
    const ck = "aec:" + uid + ":" + chiave, gia = await txn.get(ck);
    if (gia) return J({ ok: true, duplicato: true, ...vistaAethra(x, oggi) });
    if (!x.plus && !x.passAttivo) return J({ errore: "Per parlare con Mira serve il pass di questa stagione.", codice: "pass" }, 402);
    if (oggi >= tettoAethra(x)) {
      return J({ errore: "Hai esaurito i messaggi di oggi. La quota si rinnova a mezzanotte (ora italiana).",
        codice: "tetto", accesso: vistaAethra(x, oggi) }, 429);
    }
    let usato = x.plus ? "plus" : "tempo";
    if (!x.plus && !x.tempoAttivo) {
      if (x.a.crediti <= 0) return J({ errore: "Hai finito i messaggi: prendine altri o un periodo senza limiti.", codice: "crediti" }, 402);
      x.a.crediti--; usato = "credito";
      await txn.put("ae:" + uid, x.a);
    }
    await txn.put(gk, oggi + 1);
    await txn.put(ck, { usato, t: ora });
    return J({ ok: true, usato, ...vistaAethra(x, oggi + 1) });
  });
}
export async function aethraRimborsa(cx, b) {
  const { st, uid, ora } = cx;
  const chiave = String(b.chiave || "").replace(/[^\w.:-]/g, "").slice(0, 80);
  return st.transaction(async (txn) => {
    const ck = "aec:" + uid + ":" + chiave, c = await txn.get(ck);
    if (c && !c.rimborsato) {
      if (c.usato === "credito") {
        const a = (await txn.get("ae:" + uid)) || { pass: 0, crediti: 0, finoA: 0 };
        a.crediti++;
        await txn.put("ae:" + uid, a);
      }
      const gk = chiaveGiornoAethra(uid, c.t);
      await txn.put(gk, Math.max(0, ((await txn.get(gk)) || 0) - 1));
      await txn.put(ck, { ...c, rimborsato: true });
    }
    const x = await statoAethra(txn, uid, ora);
    const oggi = (await txn.get(chiaveGiornoAethra(uid, ora))) || 0;
    return J({ ok: true, accesso: vistaAethra(x, oggi) });
  });
}
// Regalo dell'admin: pass di questa stagione, messaggi e/o giorni senza limiti (non servono monete)
export async function adminAethraRegala(cx, b) {
  const { st, ora } = cx;
  const id = await st.get("n:" + String(b.nick || "").trim().toLowerCase().replace(/^@/, ""));
  if (!id) return no("Giocatore non trovato.", 404);
  const crediti = Math.max(0, Math.min(5000, Math.floor(+b.crediti || 0))), giorni = Math.max(0, Math.min(365, Math.floor(+b.giorni || 0)));
  if (!b.pass && !crediti && !giorni) return no("Scegli pass, messaggi o giorni.");
  return st.transaction(async (txn) => {
    const x = await statoAethra(txn, id, ora);
    if (b.pass) x.a.pass = x.stagione;
    x.a.crediti += crediti;
    if (giorni) x.a.finoA = Math.max(x.a.finoA || 0, ora) + giorni * 86400000;
    x.a.regali = [...(x.a.regali || []), { t: iso(ora), chi: cx.nick, pass: !!b.pass, crediti, giorni }].slice(-30);
    await txn.put("ae:" + id, x.a);
    const l = (await txn.get("r:" + id)) || [];
    l.push({ id: "ae" + ora.toString(36), monete: 0, gettoni: 0, scudi: 0, oggetto: "", quando: iso(ora),
      messaggio: "Regalo per parlare con Mira: " + [b.pass ? "pass di stagione" : "", crediti ? crediti + " messaggi" : "", giorni ? giorni + " giorni senza limiti" : ""].filter(Boolean).join(", ") + "." });
    await txn.put("r:" + id, l.slice(-50));
    return J({ ok: true, ...vistaAethra({ ...x, passAttivo: x.a.pass === x.stagione, tempoAttivo: x.a.finoA > ora }) });
  });
}


function cieloSfida(s, mosse, nick) {
  const best = {[s.a]: 0, [s.b]: 0};
  let leader, sorpasso;
  for (const m of mosse || []) {
    if (m.affinita == null) continue;
    best[m.uid] = Math.max(best[m.uid], m.affinita);
    const avanti = best[s.a] === best[s.b] ? null : best[s.a] > best[s.b] ? s.a : s.b;
    if (avanti && leader && leader !== avanti) sorpasso = nick(avanti);
    if (avanti) leader = avanti;
  }
  return {enigma: s.enigma, chiusa: !!s.vincitore || !!s.mancheChiusa, vincitore: s.vincitore ? nick(s.vincitore) : null,
    sorpasso, giocatori: [s.a, s.b].map(id => ({
      nick: nick(id), migliore: best[id], tentativi: s.g[id]?.tentativi || 0,
      ...(s.vincitore || s.mancheChiusa ? {parole: (mosse || []).filter(m => m.uid === id).map(m => m.parola)} : {})
    }))};
}

// Diretta testuale di un torneo pubblico: solo eventi già convalidati dal server (enigmi finiti, sfide decise).
// Mai parole, indizi o mosse in corso. Chi gioca nello stesso torneo la vede solo dopo aver finito la sua partita.
export async function torneoSpettatore(cx, b) {
  const { st, uid, ora } = cx;
  const id = String(b.partita || "").replace(/[^\w]/g, "").slice(0, 40);
  await avanza(cx, id);
  const t = await st.get(TK(id));
  if (!t || t.visibilita !== "pubblico") return no("Diretta non disponibile.", 404);
  if (!["in_corso", "concluso"].includes(t.stato)) return no("Diretta non disponibile per questo torneo.", 409);
  const io = t.iscritti.find((x) => x.id === uid);
  if (io && t.stato === "in_corso") {
    let finito = false;
    if (t.formato === "punteggio") { const g = t.giocatori[uid]; finito = g.uscito || (g.enigmi.length === t.enigmi.length && g.enigmi.every((x) => x && x.finito)); }
    else finito = !t.tabellone.sfide.at(-1).some((s) => !s.vincitore && (s.a === uid || s.b === uid));
    if (!finito) return no("Finisci prima la tua partita: poi puoi guardare le altre.", 409);
  }
  const nick = (x) => "@" + ((t.iscritti.find((g) => g.id === x) || {}).nick || "?");
  const cielo = async mano => {
    const mosse=await st.get("cielo-duello:"+id+":"+mano) || [];
    for (const m of mosse) if (m.affinita==null && t.profiliRivali?.[m.uid])
      m.affinita=await percentualeConMira(cx.env,"it",t.enigmi[mano].id,String(m.parola).toLowerCase(),
        await percentualeTorneo(cx.env,t.enigmi[mano].parola,m.parola));
    return mosse;
  };
  const eventi = [], duelli = [];
  let turno = "";
  if (t.formato === "punteggio") {
    turno = t.enigmi.length + " enigmi uguali per tutti";
    for (const g of t.iscritti) (t.giocatori[g.id].enigmi || []).forEach((x, i) => {
      if (x && x.finito) eventi.push({ giocatore: "@" + g.nick, tentativo: (x.risolto ? "ha risolto" : "non ha risolto") + " l'enigma " + (i + 1) + (x.risolto ? " · " + (x.punti || 0) + " punti" : ""), t: x.inizio + (x.secondi || 0) * 1000 });
    });
  } else {
    for (const round of [...t.tabellone.sfide].reverse()) {
      for (const s of round) if (!s.bye && s.enigma >= 0) {
        for (const mano of s.serie?.storia || []) if (mano.enigma !== s.enigma) {
          const g = {[s.a]: {tentativi:mano.tentativi[0]}, [s.b]: {tentativi:mano.tentativi[1]}};
          duelli.push(cieloSfida({...s, g, enigma:mano.enigma, vincitore:mano.vincitore, mancheChiusa:true}, await cielo(mano.enigma), nick));
        }
        const ultima = s.serie?.storia.at(-1);
        const live = ultima?.enigma === s.enigma ? {...s, vincitore:ultima.vincitore, mancheChiusa:true} : s;
        duelli.push(cieloSfida(live, await cielo(s.enigma), nick));
      }
    }
    turno = "Turno " + t.tabellone.turno + " di " + t.tabellone.turni;
    t.tabellone.sfide.forEach((r, k) => r.forEach((s) => {
      if (s.vincitore && !s.bye) eventi.push({ giocatore: nick(s.vincitore), tentativo: "batte " + nick(s.vincitore === s.a ? s.b : s.a) + " al turno " + (k + 1) + (s.motivo ? " (" + s.motivo + ")" : ""), t: s.scade || 0 });
    }));
  }
  eventi.sort((a, b) => b.t - a.t);
  return J({ torneo: (t.formato === "eliminazione" ? "Torneo a eliminazione" : "Torneo a punteggio") + " di @" + t.creatoreNick, turno,
    duelli, eventi: eventi.slice(0, 60).map(({ t: _t, ...e }) => e), finita: t.stato === "concluso", stato: t.stato, ...(t.risultato ? { risultato: risultatoPubblico(t) } : {}) });
}
