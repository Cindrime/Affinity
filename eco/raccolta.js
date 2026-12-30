import {testoRiservato} from "./testi_riservati.js";
import {testoGioco} from "./testi_approvati.js";
import * as Interruttori from "./interruttori.js";
import { applicaRevisione, enigmi as base, soluzioneClassica, percorsi, internazionale } from './percorsi.js';
import { copre, lingueDi, parolaComune, parzialiAccesi } from './lingue_enigma.js';
import { quasiUguali } from './varianti_enigma.js';
/** Gli enigmi del catalogo dell'app: servono anche a riconoscere i doppioni negli import (worker.js). */
export const catalogoBase = () => [...base.values()];
import * as Avventure from './avventure.js';
// Lato Raccolta (contenuti): espansioni di Mira e coda delle proposte dei giocatori.
// Regola: niente di questo file scrive negli eventi di addestramento (e:), nelle lezioni (l:) o negli errori di Mira
// (qErrori/qEliminati). L'unico passaggio verso Mira è «invia a Mira», che usa lo stesso rifaiEnigma di sempre.
import { TAGLIE, PREZZI_ESPANSIONI, PREZZO_MIN, PREZZO_MAX, MODI_SURREXI } from "./config.js";
import * as Parole from "./parole.js";
import { conNomeMira } from "./nome_guida.js";
import { LINGUE, parolaValida, controllaLingua } from "./proposte_lingue.js";

const pad9 = (n) => String(n).padStart(9, "0");
const iso = (t) => new Date(t).toISOString();
const pulisci = (t, n) => String(t == null ? "" : t).replace(/[<>\u0000-\u001f]/g, " ").trim().slice(0, n);
const chiaveQ = (id) => { const t = String(id || ""); if (!t.startsWith("aehtra-")) return base.has(t) ? "base:" + t : null; const n = +t.slice(7); return n > 0 ? "q:" + pad9(n) : null; };

// ======================= ESPANSIONI =======================
// Un enigma è «riservato» quando l'admin lo approva con destinazione espansioni: è approvato (stato ok, identico per Mira)
// ma non viene mai distribuito gratis. Le chiavi ris:/pa: stanno fuori dal record q: (che il pod legge e non cambia).
export async function idsRiservati(st) {
  const s = new Set();
  for (const [k] of await st.list({ prefix: "ris:" })) s.add(k.slice(4));
  return s;
}
function enigmaValido(v) {
  return v && v.stato === "ok" && typeof v.parola === "string" && v.parola.trim().length >= 2 &&
    Array.isArray(v.indizi) && v.indizi.filter((x) => String(x || "").trim().length >= 1).length >= 5;
}
// Un enigma vale per tutti solo se ha risposte e 5 indizi in ognuna delle 6 lingue.
export function completoIn6(v) {
  const testoValido = (x) => typeof x === "string" && x.trim().length > 0;
  return !!v?.lingue && LINGUE.every((c) => {
    const x = v.lingue[c];
    return Array.isArray(x?.accettate) && x.accettate.length > 0 && x.accettate.every(testoValido) &&
      Array.isArray(x.indizi) && x.indizi.length >= 5 && x.indizi.every(testoValido);
  });
}
export async function pool(st) {
  const out = [];
  for (const [k, r] of await st.list({ prefix: "ris:" })) {
    if (r && ["tornei", "torneo-party"].includes(r.dest)) continue; // riservati ai tornei, non alle espansioni
    const id = k.slice(4);
    if (await st.get("pa:" + id)) continue; // già in un pacchetto
    const qk = chiaveQ(id), v = qk && (await st.get(qk));
    if (enigmaValido(v)) out.push(v);
  }
  out.sort((a, b) => String(a.creato || "").localeCompare(String(b.creato || "")) || String(a.id).localeCompare(String(b.id)));
  return out;
}
export async function disponibili(st) {
  const n = (await pool(st)).length, out = {};
  for (const [t, quanti] of Object.entries(TAGLIE)) out[t] = Math.floor(n / quanti);
  return { enigmiLiberi: n, pacchetti: out };
}
function audit(p, chi, azione, nota) { p.audit = [...(p.audit || []), { t: new Date().toISOString(), chi: pulisci(chi, 30), azione, ...(nota ? { nota: pulisci(nota, 200) } : {}) }].slice(-60); }

// Sceglie gli enigmi variando le categorie (uno per categoria a giro), poi i più vecchi
function scegli(lista, n) {
  const perCat = new Map();
  for (const v of lista) { const c = v.categoria || "-"; if (!perCat.has(c)) perCat.set(c, []); perCat.get(c).push(v); }
  const out = [];
  while (out.length < n) {
    let preso = false;
    for (const l of perCat.values()) { if (l.length && out.length < n) { out.push(l.shift()); preso = true; } }
    if (!preso) break;
  }
  return out;
}
function titoloPredefinito(scelti, taglia) {
  const conta = {};
  for (const v of scelti) if (v.categoria) conta[v.categoria] = (conta[v.categoria] || 0) + 1;
  const top = Object.entries(conta).sort((a, b) => b[1] - a[1])[0];
  const nome = { piccolo: "Scintilla", medio: "Costellazione", grande: "Galassia" }[taglia];
  return top && top[1] * 2 > scelti.length ? `${nome} · ${top[0]}` : `${nome} di Mira`;
}

// Crea una BOZZA (mai pubblicata da sola). Fallisce senza toccare niente se gli enigmi non bastano.
export async function generaBozza(st, taglia, chi, ora, automatica = false) {
  const n = TAGLIE[taglia];
  if (!n) return { errore: "Taglia non valida: piccolo, medio o grande.", status: 400 };
  return st.transaction(async (txn) => {
    const liberi = await pool(txn);
    if (liberi.length < n) return { errore: `Servono ${n} enigmi approvati liberi, ce ne sono ${liberi.length}.`, status: 409, disponibili: liberi.length };
    const scelti = scegli(liberi, n);
    const num = ((await txn.get("pkN")) || 0) + 1;
    const id = "esp-" + num;
    const p = { id, taglia, titolo: titoloPredefinito(scelti, taglia), descrizione: "", prezzoMonete: PREZZI_ESPANSIONI[taglia], stato: "bozza",
      enigmi: scelti.map((v) => v.id), creato: iso(ora), versione: 1, automatica: !!automatica };
    audit(p, chi, automatica ? "bozza automatica" : "bozza", "");
    for (const v of scelti) await txn.put("pa:" + v.id, id);
    await txn.put("pk:" + id, p); await txn.put("pkN", num);
    return { ok: true, id, pacchetto: p };
  });
}
// Il job automatico: crea al massimo una bozza per taglia, solo se gli enigmi bastano e non c'è già una bozza di quella taglia
export async function autoGenera(st, ora) {
  const cfg = (await st.get("cfg:espansioni")) || { auto: false };
  if (!cfg.auto) return [];
  const fatti = [];
  const aperte = new Set();
  for (const [, p] of await st.list({ prefix: "pk:" })) if (p.stato === "bozza") aperte.add(p.taglia);
  for (const t of ["grande", "medio", "piccolo"]) {
    if (aperte.has(t)) continue;
    const r = await generaBozza(st, t, "sistema", ora, true);
    if (r.ok) fatti.push(r.id);
  }
  return fatti;
}
// ---- espansioni create dall'admin con nome e tema (es. «Miti e religioni»); gli enigmi ci vanno al momento dell'approvazione
export async function crea(st, b, chi, ora) {
  const taglia = String(b.taglia || "piccolo");
  if (!TAGLIE[taglia]) return { errore: "Taglia non valida: piccolo, medio o grande.", status: 400 };
  const titolo = pulisci(b.titolo, 60);
  if (titolo.length < 3) return { errore: "Dai un nome all'espansione.", status: 400 };
  const pr = b.prezzoMonete == null ? PREZZI_ESPANSIONI[taglia] : Math.floor(+b.prezzoMonete);
  if (!(pr >= PREZZO_MIN && pr <= PREZZO_MAX)) return { errore: `Prezzo fra ${PREZZO_MIN} e ${PREZZO_MAX} monete.`, status: 400 };
  return st.transaction(async (txn) => {
    const num = ((await txn.get("pkN")) || 0) + 1, id = "esp-" + num;
    const p = { id, taglia, titolo, descrizione: pulisci(b.descrizione, 300), tema: pulisci(b.tema || b.titolo, 200), prezzoMonete: pr, stato: "bozza",
      enigmi: [], creato: iso(ora), versione: 1, manuale: true };
    audit(p, chi, "creata", titolo);
    await txn.put("pk:" + id, p); await txn.put("pkN", num);
    return { ok: true, id, pacchetto: p };
  });
}
// Mette un enigma (già approvato per le espansioni o in approvazione) in un'espansione in bozza
export async function aggiungiTxn(txn, id, enigmaId, chi) {
  const p = await txn.get("pk:" + id);
  if (!p) return { errore: "Espansione non trovata.", status: 404 };
  if (p.stato !== "bozza") return { errore: "L'espansione è già pubblicata: creane una nuova o ritirala.", status: 409 };
  if (p.enigmi.includes(enigmaId)) return { ok: true, gia: true, pacchetto: p };
  const altro = await txn.get("pa:" + enigmaId);
  if (altro && altro !== id) return { errore: "Questo enigma è già in un'altra espansione.", status: 409 };
  if (p.enigmi.length >= TAGLIE[p.taglia]) return { errore: `L'espansione è piena (${TAGLIE[p.taglia]} enigmi): cambiale taglia o creane un'altra.`, status: 409, piena: true };
  p.enigmi.push(enigmaId); p.versione++; audit(p, chi, "aggiunto", enigmaId);
  // completa: si pubblica da sola nello Shop (se la pubblicazione automatica è accesa, come di default)
  const cfg = (await txn.get("cfg:espansioni")) || {};
  if (p.enigmi.length === TAGLIE[p.taglia] && cfg.pubblicaDaSola !== false && !p.avventura) {
    p.stato = "pronto"; p.pubblicato = new Date().toISOString(); audit(p, "sistema", "pubblicata da sola (completa)", "prezzo " + p.prezzoMonete);
  }
  await txn.put("pa:" + enigmaId, id); await txn.put("pk:" + id, p);
  return { ok: true, pacchetto: p };
}
const normTitolo = (t) => String(t || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[^a-z0-9]+/g, " ").trim();
// Mira sceglie l'espansione di un enigma: una aperta con quel titolo, oppure una nuova che crea lei (nome, tema, taglia)
export async function espansionePerAethra(st, proposta, ora) {
  const pr = typeof proposta === "string" ? { titolo: proposta } : proposta || {};
  const titolo = pulisci(pr.titolo, 60);
  if (titolo.length < 3) return null;
  return st.transaction(async (txn) => {
    for (const [, p] of await txn.list({ prefix: "pk:" })) if (p.stato === "bozza" && normTitolo(p.titolo) === normTitolo(titolo)) return p.id;
    const taglia = TAGLIE[pr.taglia] ? pr.taglia : { piccola: "piccolo", media: "medio", grande: "grande" }[String(pr.taglia || "").toLowerCase()] || "medio";
    const num = ((await txn.get("pkN")) || 0) + 1, id = "esp-" + num;
    const p = { id, taglia, titolo, descrizione: pulisci(pr.descrizione, 300), tema: pulisci(pr.tema || titolo, 200), prezzoMonete: PREZZI_ESPANSIONI[taglia],
      stato: "bozza", enigmi: [], creato: iso(ora), versione: 1, daAethra: true };
    audit(p, "Mira", "creata da Mira", titolo);
    await txn.put("pk:" + id, p); await txn.put("pkN", num);
    return id;
  });
}
// Espansione piena al momento dell'approvazione: si continua in «Titolo II», «III»… con lo stesso tema
export async function seguito(st, id, ora) {
  const p = await st.get("pk:" + id);
  if (!p || p.avventura) return null;
  const base = p.titolo.replace(/\s+(II|III|IV|V|VI|VII|VIII|IX|X)$/, "");
  const romani = ["II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"];
  for (const r of romani) {
    const nuovo = await espansionePerAethra(st, { titolo: base + " " + r, tema: p.tema, descrizione: p.descrizione, taglia: p.taglia }, ora);
    const q = await st.get("pk:" + nuovo);
    if (q && q.stato === "bozza" && q.enigmi.length < TAGLIE[q.taglia]) return nuovo;
  }
  return null;
}
// Elenco per Mira: espansioni aperte con i posti liberi (le sceglie lei quando crea gli enigmi)
export async function aperte(st) {
  const out = [];
  for (const [, p] of await st.list({ prefix: "pk:" })) if (p.stato === "bozza")
    out.push({ id: p.id, titolo: p.titolo, tema: p.tema || "", taglia: p.taglia, liberi: TAGLIE[p.taglia] - p.enigmi.length });
  return out;
}
// Chiede a Mira enigmi apposta per un'espansione (il pod li crea sul tema e li manda all'admin già destinati)
export async function chiediAethra(st, id, quanti, chi) {
  return st.transaction(async (txn) => {
    const p = await txn.get("pk:" + id);
    if (!p || p.stato !== "bozza") return { errore: "Si chiede solo per un'espansione in bozza.", status: 409 };
    const n = Math.max(0, Math.min(60, Math.floor(+quanti || 0)));
    p.richiesta = n ? { quanti: n, t: new Date().toISOString() } : null;
    audit(p, chi, n ? "chiesti a Mira " + n + " enigmi" : "richiesta a Mira annullata");
    await txn.put("pk:" + id, p);
    return { ok: true, pacchetto: p };
  });
}
export async function richiestePod(st) {
  const out = [];
  for (const [, p] of await st.list({ prefix: "pk:" })) if (p.stato === "bozza" && p.richiesta && p.richiesta.quanti > 0)
    out.push({ id: p.id, titolo: p.titolo, tema: p.tema || p.titolo, descrizione: p.descrizione || "", quanti: p.richiesta.quanti });
  return out;
}
// Il pod ha creato un enigma per l'espansione: la richiesta scende di uno
export async function ricevutoPerEspansione(st, id) {
  const p = await st.get("pk:" + id);
  if (p && p.richiesta && p.richiesta.quanti > 0) { p.richiesta.quanti--; if (!p.richiesta.quanti) p.richiesta = null; await st.put("pk:" + id, p); }
}
export async function modifica(st, id, b, chi) {
  return st.transaction(async (txn) => {
    const p = await txn.get("pk:" + id);
    if (!p) return { errore: "Pacchetto non trovato.", status: 404 };
    if (p.stato !== "bozza") return { errore: "Si modificano solo le bozze: ritiralo e creane un altro.", status: 409 };
    if (p.avventura && ((b.togli || []).length || b.completa || (b.taglia && b.taglia !== p.taglia))) return { errore: "Per cambiare la struttura importa una nuova bozza dell’avventura.", status: 409 };
    if (b.avventura != null && !Avventure.validaPercorso(b.avventura, p.enigmi)) return { errore: "Il percorso deve collegare tutti gli enigmi, una sola volta, in capitoli da cinque.", status: 400 };
    const note = [];
    if (b.avventura != null) { p.avventura = b.avventura; note.push("trama e percorso"); }
    if (b.titolo != null) { const t = pulisci(b.titolo, 60); if (t.length < 3) return { errore: "Titolo troppo corto.", status: 400 }; p.titolo = t; note.push("titolo"); }
    if (b.descrizione != null) { p.descrizione = pulisci(b.descrizione, 300); note.push("descrizione"); }
    if (b.tema != null) { p.tema = pulisci(b.tema, 200); note.push("tema"); }
    if (b.taglia != null && b.taglia !== p.taglia) {
      if (!TAGLIE[b.taglia]) return { errore: "Taglia non valida.", status: 400 };
      if (p.enigmi.length > TAGLIE[b.taglia]) return { errore: "Ci sono più enigmi di quanti ne entrano in quella taglia: togline prima.", status: 409 };
      p.taglia = b.taglia; note.push("taglia " + b.taglia);
    }
    if (b.prezzoMonete != null) {
      const pr = Math.floor(+b.prezzoMonete);
      if (!(pr >= PREZZO_MIN && pr <= PREZZO_MAX)) return { errore: `Prezzo fra ${PREZZO_MIN} e ${PREZZO_MAX} monete.`, status: 400 };
      p.prezzoMonete = pr; note.push("prezzo " + pr);
    }
    for (const eid of Array.isArray(b.togli) ? b.togli.map(String) : []) {
      if (!p.enigmi.includes(eid)) continue;
      p.enigmi = p.enigmi.filter((x) => x !== eid); await txn.delete("pa:" + eid); note.push("tolto " + eid);
    }
    if (b.completa) { // riempie i posti liberi con altri enigmi del pool
      const manca = TAGLIE[p.taglia] - p.enigmi.length;
      if (manca > 0) {
        const altri = scegli(await pool(txn), manca);
        if (altri.length < manca) return { errore: "Non ci sono abbastanza enigmi liberi per completarlo.", status: 409 };
        for (const v of altri) { p.enigmi.push(v.id); await txn.put("pa:" + v.id, id); }
        note.push("completato");
      }
    }
    p.versione++; audit(p, chi, "modifica", note.join(", "));
    await txn.put("pk:" + id, p);
    return { ok: true, pacchetto: p };
  });
}
export async function pubblica(st, id, chi) {
  return st.transaction(async (txn) => {
    const p = await txn.get("pk:" + id);
    if (!p) return { errore: "Pacchetto non trovato.", status: 404 };
    if (p.stato === "pronto") return { ok: true, pacchetto: p, gia: true };
    if (p.stato !== "bozza") return { errore: "Questo pacchetto non si può pubblicare.", status: 409 };
    if (p.enigmi.length !== TAGLIE[p.taglia]) return { errore: `Il pacchetto ${p.taglia} deve avere ${TAGLIE[p.taglia]} enigmi (ora ${p.enigmi.length}).`, status: 409 };
    for (const eid of p.enigmi) {
      const v = await txn.get(chiaveQ(eid));
      if (!enigmaValido(v)) return { errore: `L'enigma ${eid} non è più approvato o è incompleto: toglilo e completa il pacchetto.`, status: 409 };
    }
    if (p.avventura) {
      if (!Avventure.validaPercorso(p.avventura, p.enigmi)) return { errore: "Il percorso narrativo è incompleto.", status: 409 };
      p.snapshot = [];
      for (const eid of p.enigmi) p.snapshot.push(await txn.get(chiaveQ(eid)));
    }
    p.stato = "pronto"; p.pubblicato = new Date().toISOString(); audit(p, chi, "pubblicato", "prezzo " + p.prezzoMonete);
    await txn.put("pk:" + id, p);
    return { ok: true, pacchetto: p };
  });
}
// Ritira dallo Shop: chi l'ha già comprato lo tiene. Una bozza scartata libera i suoi enigmi.
export async function ritira(st, id, chi, motivo) {
  return st.transaction(async (txn) => {
    const p = await txn.get("pk:" + id);
    if (!p) return { errore: "Pacchetto non trovato.", status: 404 };
    if (p.stato === "bozza") { for (const eid of p.enigmi) await txn.delete("pa:" + eid); p.stato = "scartato"; p.enigmi = []; }
    else if (p.stato === "pronto") p.stato = "ritirato";
    else return { ok: true, pacchetto: p };
    audit(p, chi, p.stato, motivo || "");
    await txn.put("pk:" + id, p);
    return { ok: true, pacchetto: p };
  });
}
export async function elencoAdmin(st) {
  const out = [];
  for (const [, p] of await st.list({ prefix: "pk:" })) out.push(p);
  out.sort((a, b) => String(b.creato).localeCompare(String(a.creato)));
  return out;
}
// Metadati senza parola né indizi: quello che vede chi non ha comprato
async function metadati(st, p) {
  const cat = {}, diff = {};
  for (const eid of p.enigmi) { const v = p.snapshot?.find(e => e.id === eid) || await st.get(chiaveQ(eid)); if (!v) continue; if (v.categoria) cat[v.categoria] = (cat[v.categoria] || 0) + 1; const d = v.difficolta || "normal"; diff[d] = (diff[d] || 0) + 1; }
  return { categorie: cat, difficolta: diff };
}
export async function vistaPubblica(st, p) {
  let narrativa = {};
  if (p.avventura) {
    narrativa.racconto = { prologo: p.avventura.prologo, scena: p.avventura.scena, premio: p.avventura.premio,
      capitoli: p.avventura.capitoli.map(c => ({ titolo: c.titolo, tappe: c.tappe.length })) };
    if (p.stato === "pronto") {
      const id = p.avventura.tappe[0].enigma;
      const enigma = p.snapshot?.find(e => e.id === id) || await st.get(chiaveQ(id));
      if (enigmaValido(enigma)) narrativa.demo = { id, parola: enigma.parola, indizi: enigma.indizi, forme: enigma.forme || [],
        difficolta: enigma.difficolta, definizione: enigma.definizione || enigma.indizi.at(-1),
        prima: p.avventura.tappe[0].prima, dopo: p.avventura.tappe[0].dopo };
    }
  }
  return { ...narrativa, id: p.id, taglia: p.taglia, titolo: conNomeMira(p.titolo), tema: p.tema || "", descrizione: conNomeMira(p.descrizione || ""), prezzoMonete: p.prezzoMonete, stato: p.stato === "pronto" ? "pronto" : p.stato,
    numeroEnigmi: p.enigmi.length, versione: p.versione, ...(await metadati(st, p)) };
}
export async function pubblicati(st) {
  const out = [];
  for (const [, p] of await st.list({ prefix: "pk:" })) if (p.stato === "pronto") out.push(await vistaPubblica(st, p));
  return out;
}
export async function scheda(st, id) {
  const p = await st.get("pk:" + id);
  return p ? { pacchetto: p, vista: await vistaPubblica(st, p) } : null;
}
// Contenuto completo: SOLO dopo che Utenti ha registrato la proprietà
export async function contenuto(st, id) {
  const p = await st.get("pk:" + id);
  if (!p) return null;
  const enigmi = [];
  for (const eid of p.enigmi) {
    const v = testoRiservato(p.snapshot?.find(e => e.id === eid) || await st.get(chiaveQ(eid))); if (!v) continue;
    enigmi.push({ id: v.id, parola: v.parola, indizi: v.indizi, ...(v.lingue ? { lingue: v.lingue } : {}), ...(v.spiegazioni ? { spiegazioni: v.spiegazioni } : {}), ...(v.definizione ? { definizione: v.definizione } : {}), difficolta: v.difficolta || "normal", ...(v.forme ? { forme: v.forme } : {}),
      ...(v.categoria ? { categoria: v.categoria, sottocategoria: v.sottocategoria } : {}) });
  }
  return { id: p.id, titolo: conNomeMira(p.titolo), enigmi, ...(p.avventura ? { avventura: p.avventura } : {}) };
}

// ======================= PROPOSTE DEI GIOCATORI =======================
export const MOTIVI = { ambiguita: "Ambiguità", progressione: "Progressione degli indizi", fatti: "Fatti errati", duplicato: "Duplicato", inadatto: "Contenuti inadatti", lingua: "Lingua", altro: "Altro" };
const STATI_APERTI = new Set(["in_attesa_admin"]);
const chiaveP = (id) => { const t = String(id || ""); if (!t.startsWith("prop-")) return null; const n = +t.slice(5); return n > 0 ? "pr:" + pad9(n) : null; };
export const ePropostaId = (id) => !!chiaveP(id);

// la parola di una proposta in un'altra lingua non deve scontrarsi con una parola italiana uguale («vela»)
const chiaveParola = (p) => (!p.lingua || p.lingua === "it" ? "" : p.lingua + ":") + p.parola;
const ERRORI_PROPOSTA = { "contiene la parola o la sua radice": "Un indizio contiene la parola: riscrivilo.", "vuoto": "Un indizio è vuoto." };
export async function proponi(st, x, ora) {
  // dicembre 2026: si può proporre in una qualsiasi delle 6 lingue; il resto lo prepara il server
  const lingua = LINGUE.includes(x.lingua) ? x.lingua : "it";
  const parola = String(x.parola || "").toLowerCase().trim().slice(0, 40);
  const indizi = (Array.isArray(x.indizi) ? x.indizi : []).map((t) => pulisci(t, 160)).filter((t) => t.length >= 1).slice(0, 5);
  if (!parolaValida(parola, lingua) || indizi.length < 5) return { errore: "Servono la parola e 5 indizi.", status: 400 };
  if (indizi.some((t) => t.toLowerCase().includes(parola.slice(0, Math.max(4, parola.length - 2))))) return { errore: "Un indizio contiene la parola: riscrivilo.", status: 400 };
  const c = controllaLingua(lingua, [parola, ...(Array.isArray(x.forme) ? x.forme : [])], indizi);
  if (c.errori.length) {
    const t = c.errori[0], chiave = Object.keys(ERRORI_PROPOSTA).find((k) => t.includes(k));
    return { errore: chiave ? ERRORI_PROPOSTA[chiave] : "Controlla gli indizi: " + t + ".", status: 400 };
  }
  const chiaveP0 = chiaveParola({ lingua, parola });
  return st.transaction(async (txn) => {
    if ((lingua === "it" && (await txn.get("qd:" + parola))) || (await txn.get("prd:" + chiaveP0))) return { errore: "Esiste già un enigma con questa parola: provane un'altra.", status: 409 };
    const autoreId = String(x.autoreId || "").slice(0, 40);
    const ck = "qp:" + autoreId + ":" + new Date(ora).toLocaleDateString("sv-SE", { timeZone: "Europe/Rome" }), n0 = (await txn.get(ck)) || 0;
    if (n0 >= 5) return { errore: "Puoi proporre al massimo 5 enigmi al giorno.", status: 429 };
    const n = ((await txn.get("prN")) || 0) + 1, id = "prop-" + n;
    const p = { id, parola, indizi, lingua, originale: { parola, indizi, lingua }, autore: String(x.autore || "").slice(0, 20), autoreId, stato: "in_attesa_admin", creato: iso(ora),
      storia: [{ t: iso(ora), azione: "proposta", da: "autore" }], ...(c.avvisi.length ? { avvisi: c.avvisi } : {}) };
    await txn.put("pr:" + pad9(n), p); await txn.put("prN", n); await txn.put("prd:" + chiaveP0, id); await txn.put(ck, n0 + 1);
    await txn.put("pra:" + autoreId + ":" + pad9(n), 1);
    return { ok: true, id, stato: p.stato };
  });
}
export async function elencoProposte(st, filtro = "in_attesa_admin") {
  const out = [], conta = {};
  for (const [, p] of await st.list({ prefix: "pr:", reverse: true })) {
    conta[p.stato] = (conta[p.stato] || 0) + 1;
    if (filtro === "tutte" || p.stato === filtro) out.push(p);
  }
  return { proposte: out.slice(0, 300), conta, motivi: MOTIVI };
}
// Proposta in attesa come la vede la vecchia schermata admin (rotta gestione/enigmi): stesse chiavi di un enigma
export function comeEnigma(p) {
  const s = p.schede || {};
  return { id: p.id, parola: p.parola, indizi: p.indizi, difficolta: s.difficolta || "normal", origine: "giocatore", autore: p.autore, creato: p.creato, stato: "nuovo", proposta: true, statoProposta: p.stato,
    lingua: p.lingua || "it", ...(s.portata ? { portata: s.portata, motivoPortata: s.motivoPortata } : {}), ...(s.lingue ? { lingue: s.lingue, madre: s.madre } : {}),
    ...(s.semaforo ? { semaforoLingue: s.semaforo } : {}), ...(p.avvisi ? { avvisi: p.avvisi } : {}) };
}
// azione: approva | invia_aethra | rifiuta | cancella
export async function decidi(rac, id, b, chi, ora) {
  const st = rac.ctx.storage, k = chiaveP(id);
  if (!k) return { errore: "Proposta non trovata.", status: 404 };
  const azione = String(b.azione || "");
  const codice = MOTIVI[b.motivoCodice] ? b.motivoCodice : "", motivo = pulisci(b.motivo, 300);
  if (!["approva", "invia_aethra", "rifiuta", "cancella"].includes(azione)) return { errore: "Azione non valida.", status: 400 };
  if (azione === "rifiuta" && motivo.length < 3 && !codice) return { errore: "Per rifiutare serve un motivo.", status: 400 };
  const r = await st.transaction(async (txn) => {
    const p = await txn.get(k);
    if (!p) return { errore: "Proposta non trovata.", status: 404 };
    if (p.stato === "cancellata") return { errore: "Proposta cancellata.", status: 409 };
    if (!STATI_APERTI.has(p.stato) && azione !== "cancella") {
      if ((azione === "approva" && p.stato === "approvata") || (azione === "rifiuta" && p.stato === "rifiutata") || (azione === "invia_aethra" && p.stato === "inviata_ad_aethra")) return { ok: true, gia: true, proposta: p };
      return { errore: "La proposta è già stata decisa (" + p.stato + ").", status: 409 };
    }
    const voce = { t: iso(ora), azione, da: "admin", chi: pulisci(chi, 30), ...(codice ? { motivoCodice: codice } : {}), ...(motivo ? { motivo } : {}) };
    p.storia = [...p.storia, voce];
    if (azione === "rifiuta") {
      p.stato = "rifiutata"; p.motivoPubblico = [codice ? MOTIVI[codice] : "", motivo].filter(Boolean).join(": "); p.decisione = voce;
      await txn.delete("prd:" + chiaveParola(p));
      await txn.put(k, p);
      return { ok: true, proposta: p };
    }
    if (azione === "cancella") {
      p.stato = "cancellata"; p.decisione = voce; p.motivoPubblico = motivo || "Proposta rimossa dall'admin.";
      await txn.delete("prd:" + chiaveParola(p));
      await txn.put(k, p);
      return { ok: true, proposta: p };
    }
    // la versione nella lingua del gioco (oggi l'italiano): quella del giocatore se ha scritto in italiano,
    // altrimenti quella preparata dal server; le altre lingue e l'etichetta viaggiano con l'enigma
    const sch = p.schede || null, itPronto = sch && sch.lingue && sch.lingue.it;
    const straniera = !!p.lingua && p.lingua !== "it", locale = straniera && sch && sch.portata === p.lingua;
    if (straniera && !itPronto && !locale) return { errore: "La proposta è ancora in preparazione nelle 6 lingue: riprova tra un minuto.", status: 409 };
    const base = straniera && !locale ? { parola: String(itPronto.accettate[0] || "").toLowerCase(), indizi: itPronto.indizi } : { parola: p.parola, indizi: p.indizi };
    if (!base.parola) return { errore: "La versione italiana non è pronta.", status: 409 };
    const chiaveQd = "qd:" + (locale ? p.lingua + ":" : "") + base.parola;
    if (await txn.get(chiaveQd)) return { errore: "Nel frattempo è entrato un enigma con la stessa parola: rifiutala come duplicato.", status: 409 };
    // approva o invia a Mira: entra nella coda degli enigmi come oggi (stesso formato dei record q:)
    const n = ((await txn.get("qN")) || 0) + 1, eid = "aehtra-" + n;
    const v = { ...(locale ? { lingua: p.lingua } : {}), parola: base.parola, indizi: [...base.indizi], difficolta: (sch && sch.difficolta) || "normal", id: eid, creato: iso(ora), origine: "giocatore", autore: p.autore, autoreId: p.autoreId, propostaId: p.id,
      ...(sch ? { portata: sch.portata, motivoPortata: sch.motivoPortata, lingue: sch.lingue, ...(sch.categoria ? { categoria: sch.categoria } : {}) } : {}),
      ...(itPronto && (p.lingua !== "it" || JSON.stringify(itPronto.indizi) === JSON.stringify(p.indizi)) && itPronto.spiegazioni?.length === 5 ? { spiegazioni: itPronto.spiegazioni } : {}) };
    if (azione === "approva") { v.stato = "ok"; v.revisionato = iso(ora); v.premiato = true; }
    await txn.put("q:" + pad9(n), v); await txn.put("qN", n); await txn.put(chiaveQd, 1); await txn.delete("prd:" + chiaveParola(p));
    p.enigmaId = eid; p.stato = azione === "approva" ? "approvata" : "inviata_ad_aethra";
    if (azione === "approva") p.decisione = voce;
    await txn.put(k, p);
    return { ok: true, proposta: p, chiaveQ: "q:" + pad9(n), enigma: v, primaVolta: true };
  });
  if (r.ok && r.primaVolta) {
    await st.put("qVersione", ((await st.get("qVersione")) || 0) + 1);
    if (azione === "invia_aethra") await rac.rifaiEnigma(r.chiaveQ, r.enigma, motivo || (codice ? MOTIVI[codice] : "proposta di un giocatore: rendila un enigma valido"));
  }
  return r;
}
// Quando l'admin decide sull'enigma tornato da Mira (rotte di sempre), la proposta segue
export async function seguiEnigma(st, v, esito, motivo) {
  if (!v || !v.propostaId) return;
  const k = chiaveP(v.propostaId), p = k && (await st.get(k));
  if (!p || p.stato !== "inviata_ad_aethra") return;
  const voce = { t: new Date().toISOString(), azione: esito === "ok" ? "approvata dopo Mira" : "rifiutata dopo Mira", da: "admin", ...(motivo ? { motivo: pulisci(motivo, 300) } : {}) };
  p.storia = [...p.storia, voce]; p.decisione = voce;
  p.stato = esito === "ok" ? "approvata" : "rifiutata";
  if (esito !== "ok") p.motivoPubblico = pulisci(motivo, 300) || "Non è diventato un enigma valido.";
  else { p.indiziPubblicati = v.indizi; }
  await st.put(k, p);
}
export async function annullaDaAutore(st, id, autoreId, ora) {
  const k = chiaveP(id);
  return st.transaction(async (txn) => {
    const p = k && (await txn.get(k));
    if (!p || p.autoreId !== autoreId) return { errore: "Proposta non trovata.", status: 404 };
    if (p.stato !== "in_attesa_admin") return { errore: "Puoi ritirarla solo finché l'admin non ha deciso.", status: 409 };
    p.stato = "cancellata"; p.motivoPubblico = "Ritirata da te."; p.storia = [...p.storia, { t: iso(ora), azione: "ritirata", da: "autore" }];
    await txn.delete("prd:" + chiaveParola(p)); await txn.put(k, p);
    return { ok: true };
  });
}
// Quello che vede l'autore: stato e motivazione, senza dati privati dell'admin
export async function mieProposte(st, autoreId) {
  const out = [];
  for (const [k] of await st.list({ prefix: "pra:" + autoreId + ":", reverse: true, limit: 100 })) {
    const p = await st.get("pr:" + k.split(":").pop()); if (!p) continue;
    let stato = p.stato;
    if (stato === "inviata_ad_aethra" && p.enigmaId) {
      const v = await st.get(chiaveQ(p.enigmaId));
      stato = !v ? "rifiutata" : v.stato === "revisione" ? "in_revisione_aethra" : "in_attesa_admin_dopo_aethra";
    }
    out.push({ id: p.id, parola: p.parola, indizi: p.indizi, stato, motivo: p.motivoPubblico || "", creato: p.creato,
      storia: p.storia.map((s) => ({ t: s.t, azione: s.azione, ...(s.da === "admin" && s.motivo && (s.azione === "rifiuta" || s.azione.startsWith("rifiutata")) ? { motivo: s.motivo } : {}) })) });
  }
  return out;
}

// ======================= TORNEI MAI SENZA ENIGMI (19/12/2026) =======================
// Se gli enigmi riservati dall'admin ai tornei con monete non bastano, il server completa da solo con il catalogo:
// solo enigmi approvati che ci sono nelle lingue di chi gioca (stessa parola per tutti; in tutte e 6 se il torneo
// non dice le lingue), mai quelli
// delle espansioni, del Daily o con la soluzione della Classica. Prima i nuovi di Mira (q:), poi il catalogo dell'app;
// gli ultimi RECENTI_TORNEI usati nei tornei si evitano, e si riprendono (i più vecchi prima) solo se non c'è altro.
// Gli enigmi scelti vengono salvati nel torneo, quindi sono uguali per tutti i giocatori di quel torneo.
export const CHIAVE_RIPIEGO_TORNEI = "cfg:tornei-catalogo:v1";
const CHIAVE_RECENTI_TORNEI = "tornei-cat-recenti", RECENTI_TORNEI = 400;
export async function ripiegoTorneiAcceso(st) { return ((await st.get(CHIAVE_RIPIEGO_TORNEI)) || {}).attivo !== false; }
const LINGUE_ESTERE = LINGUE.filter((c) => c !== "it");
const completoEstere = (v) => !!v?.lingue && LINGUE_ESTERE.every((c) => { const x = v.lingue[c]; return Array.isArray(x?.accettate) && x.accettate.length > 0 && Array.isArray(x.indizi) && x.indizi.length >= 5 && x.indizi.every((t) => typeof t === "string" && t.trim()); });
// Un enigma approvato può uscire nelle partite tra più giocatori? Con l'interruttore acceso basta che abbia una lingua.
const valeOnline = (v, parziali) => parziali ? lingueDi(v, 5).length > 0 : internazionale(v) && completoIn6(v);
const LINGUE_QUI = new Set(LINGUE);
/** Le lingue chieste da un torneo (?lingue=it,en). Senza elenco: tutte e 6, come prima. */
const lingueChieste = (u) => { const l = String(u.searchParams.get("lingue") || "").split(",").filter((x) => LINGUE_QUI.has(x)); return l.length ? [...new Set(l)] : null; };
const perTorneo = (v) => ({ id: v.id, ...(v.lingua ? { lingua: v.lingua } : {}), parola: v.parola, indizi: v.indizi.slice(0, 5), difficolta: v.difficolta || "normal", ...(v.portata ? { portata: v.portata } : {}), ...(v.forme ? { forme: v.forme } : {}), ...(v.spiegazioni ? { spiegazioni: v.spiegazioni } : {}), ...(v.lingue ? { lingue: v.lingue } : {}) });
const idsEspansioniBase = new Set(Object.values(percorsi.espansioni || {}).flat());
async function candidatiCatalogoTornei(st, esclusi, lingue = null) {
  if (!(await parzialiAccesi(st))) lingue = null;
  const riservati = await idsRiservati(st);
  const oggi = new Date().toLocaleDateString("sv-SE", { timeZone: "Europe/Rome" });
  const daily = new Set([...((await st.get("dyCoda")) || []), (await st.get("dy:" + oggi)) || ""]);
  const via = (id) => esclusi.has(id) || riservati.has(id) || daily.has(id);
  const nuovi = [], app = [], modifiche = new Map([...(await st.list({ prefix: "cb:" })), ...(await st.list({ prefix: "pt:" }))]);
  for (const [, originale] of await st.list({ prefix: "q:" })) {
    const v = testoGioco(originale); // testi rivisti in 6 lingue (PR 839), come nel resto del gioco
    if (!enigmaValido(v) || via(v.id) || v.perEspansione || !(lingue ? copre(v, lingue) : internazionale(v) && completoIn6(v)) || soluzioneClassica(v)) continue;
    nuovi.push(v);
  }
  for (const v of base.values()) {
    if (via(v.id) || idsEspansioniBase.has(v.id) || !enigmaValido({ ...v, stato: "ok" }) || !(lingue ? copre(v, lingue) : internazionale(v) && completoEstere(v)) || soluzioneClassica(v)) continue;
    // il catalogo può essere stato tolto, fermato o corretto dall'admin (cb:), o reso di una sola lingua (pt:)
    const cb = modifiche.get("cb:" + v.id), pt = modifiche.get("pt:" + v.id);
    if ((cb && cb.stato !== "ok") || (pt && pt.portata && !(lingue ? copre({ ...v, portata: pt.portata }, lingue) : pt.portata === "internazionale"))) continue;
    app.push(cb && Array.isArray(cb.indizi) && cb.indizi.length >= 5 ? { ...v, indizi: cb.indizi } : v);
  }
  return [...nuovi, ...app];
}
// Per la verifica dal vivo e il pannello: quanti enigmi può usare ora un torneo con monete (niente id né parole)
export async function torneiPronti(st) {
  let riservatiLiberi = 0;
  for (const [k, r] of await st.list({ prefix: "ris:" })) if (r && r.dest === "tornei") {
    const id = k.slice(4), v = await st.get(chiaveQ(id));
    if (enigmaValido(v) && !soluzioneClassica(v) && !(await st.get("tu:" + id))) riservatiLiberi++;
  }
  const ripiego = await ripiegoTorneiAcceso(st), catalogo = ripiego ? (await candidatiCatalogoTornei(st, new Set())).length : 0;
  return { pronti: riservatiLiberi + catalogo >= 5, riservatiLiberi, ripiegoCatalogo: ripiego, catalogo };
}
async function catalogoTornei(st, esclusi, quanti, lingue = null) {
  const tutti = await candidatiCatalogoTornei(st, esclusi, lingue);
  const recenti = (await st.get(CHIAVE_RECENTI_TORNEI)) || [], posto = new Map(recenti.map((id, i) => [id, i]));
  const mescola = (a) => { for (let i = a.length - 1; i > 0; i--) { const j = crypto.getRandomValues(new Uint32Array(1))[0] % (i + 1); [a[i], a[j]] = [a[j], a[i]]; } return a; };
  const freschi = mescola(tutti.filter((v) => !posto.has(v.id)));
  // prima i nuovi di Mira, poi quelli dell'app (stabile dopo il mescolamento)
  freschi.sort((a, b) => (String(a.id).startsWith("aehtra-") ? 0 : 1) - (String(b.id).startsWith("aehtra-") ? 0 : 1));
  const giaVisti = tutti.filter((v) => posto.has(v.id)).sort((a, b) => posto.get(a.id) - posto.get(b.id));
  return [...freschi, ...giaVisti].slice(0, quanti);
}

// ======================= ROTTE INTERNE DELLA RACCOLTA =======================
// /api/eco-int/* : solo con la chiave interna (le chiamano Utenti e il pannello admin passando dal Worker)
export async function rotte(rac, pth, req, token, ora) {
  if (!pth.startsWith("/api/eco-int/")) return null;
  if (req.headers.get("x-admin") !== token) return Response.json({ errore: "no" }, { status: 403 });
  const st = rac.ctx.storage, u = new URL(req.url), cosa = pth.slice("/api/eco-int/".length);
  let b = {};
  if (req.method === "POST") { try { b = JSON.parse((await req.text()) || "{}"); } catch (e) { return Response.json({ errore: "json" }, { status: 400 }); } }
  const R = (x) => Response.json(x, { status: x && x.status && x.errore ? x.status : 200 });
  const chi = String(b.chi || u.searchParams.get("chi") || "admin");
  switch (cosa) {
    case "catalogo-ripartisci": return R(await applicaRevisione(st, chi, ora));
    case "espansioni-pubblicate": return R({ pacchetti: await pubblicati(st) });
    // Cervello unico dell'IA di Allusive (eco/cervello.js): solo «mira»
    case "cervello": {
      if (req.method === "POST") {
        if (b.scelta !== "mira") return R({ errore: "Scelta non valida.", status: 400 });
        await st.put("cfg:cervello", { scelta: b.scelta, chi, t: iso(ora) });
      }
      return R({ scelta: ((await st.get("cfg:cervello")) || {}).scelta || "mira" });
    }
    case "espansione": { const s = await scheda(st, u.searchParams.get("id") || ""); return R(s ? { vista: s.vista } : { errore: "non trovato", status: 404 }); }
    case "espansione-contenuto": { const c = await contenuto(st, u.searchParams.get("id") || ""); return R(c || { errore: "non trovato", status: 404 }); }
    case "id-premiabile": {
      // Solo per i premi differiti. Non inviamo soluzioni o contenuti all'altro oggetto.
      const id = u.searchParams.get("id") || "";
      const v = /^aehtra-[1-9]\d{0,8}$/.test(id) ? await st.get(chiaveQ(id)) : null;
      return R({ premiabile: v?.id === id && !!enigmaValido(v) });
    }
    case "risposta": {
      const v = testoRiservato(testoGioco(await st.get(chiaveQ(u.searchParams.get("id") || ""))));
      return R(v ? { difficolta: v.difficolta || "normal", forme: [v.parola, ...(Array.isArray(v.forme) ? v.forme : [])], ...(v.lingua ? { lingua: v.lingua } : {}), ...(v.lingue ? { lingue: v.lingue } : {}) } : { forme: [] });
    }
    // Duelli in più lingue: enigmi approvati, ognuno con le lingue che ha (25/12/2026; prima solo quelli completi in 6).
    // Chi sceglie l'enigma guarda le lingue dei giocatori (eco/duelli_vari.js).
    // Esclusi quelli riservati (Daily, espansioni, tornei), come per la lista dei telefoni.
    case "duello-pool": {
      const riservati = new Set([...((await st.get("dyCoda")) || []), ...(await idsRiservati(st))]);
      const catalogo = new Map([...base.values()].map((e) => [e.parola, e]));
      const parziali = await parzialiAccesi(st), out = [];
      for (const [, originale] of await st.list({ prefix: "q:" })) {
        const v = testoGioco(originale);
        // stessa parola del catalogo: entra se gli indizi sono diversi (28/12/2026), se sono uguali o quasi vale quella del catalogo
        const gia = catalogo.get(parolaComune(v));
        if (!enigmaValido(v) || riservati.has(v.id) || !valeOnline(v, parziali) || (gia && quasiUguali(gia, v))) continue;
        out.push({ id: v.id, ...(v.lingua ? { lingua: v.lingua } : {}), ...(v.parolaIt ? { parolaIt: v.parolaIt } : {}), parola: v.parola, forme: Array.isArray(v.forme) ? v.forme : [], indizi: v.indizi.slice(0, 5), difficolta: v.difficolta || "normal",
          portata: v.portata || "internazionale", lingue: v.lingue || {}, ...(v.spiegazioni ? { spiegazioni: v.spiegazioni } : {}) });
      }
      // enigmi del catalogo sospesi o tolti: mai nei duelli; resi di una lingua sola: solo tra chi gioca in quella
      const fermi = [], portate = {};
      for (const [, v] of await st.list({ prefix: "cb:" })) if (v.stato !== "ok") fermi.push(v.id);
      for (const [k, x] of await st.list({ prefix: "pt:" })) if (x.portata !== "internazionale") { if (parziali) portate[k.slice(3)] = x.portata; else fermi.push(k.slice(3)); }
      return R({ enigmi: out, fermi, portate });
    }
    case "torneo-enigmi": {
      const n = Math.max(1, Math.min(128, +(u.searchParams.get("n") || 5)));
      // lingue di chi gioca; via: già nel torneo; libera: riservati tornati liberi perché sostituiti prima dell'inizio
      const lingue = lingueChieste(u), elenco = (k) => String(u.searchParams.get(k) || "").split(",").filter(Boolean);
      const via = new Set(elenco("via"));
      if (u.searchParams.get("pubblico") === "1") {
        // tornei con monete: solo enigmi riservati ai tornei (mai sui telefoni), ognuno usato in un solo torneo
        return R(await st.transaction(async (txn) => {
          const finale = u.searchParams.get("finale");
          const chiaveFinale = /^(?:finale(?:[0-9]{6}|[0-9]{8})|mondiale[0-9]{4}|qual[0-9]{8}(?:est|ovest|sud)?t[0-9]+)$/.test(finale || "") ? "riserva:" + finale : null;
          const gia = chiaveFinale && await txn.get(chiaveFinale);
          if (gia) return gia;
          const liberi = [];
          for (const [k, r] of await txn.list({ prefix: "ris:" })) {
            if (!r || r.dest !== "tornei") continue;
            const id = k.slice(4);
            if (via.has(id) || await txn.get("tu:" + id)) continue;
            const v = testoRiservato(await txn.get(chiaveQ(id)));
            if (enigmaValido(v) && !soluzioneClassica(v) && (!lingue || copre(v, lingue))) liberi.push(v);
          }
          const min = Math.max(1, Math.min(n, +(u.searchParams.get("min") || n)));
          for (let i = liberi.length - 1; i > 0; i--) { const j = crypto.getRandomValues(new Uint32Array(1))[0] % (i + 1); [liberi[i], liberi[j]] = [liberi[j], liberi[i]]; }
          const scelti = liberi.slice(0, n);
          // 19/12/2026 (Andrei): i tornei non restano MAI senza enigmi. Prima quelli riservati dall'admin,
          // poi il resto si pesca da solo dal catalogo (interruttore «Tornei pescano dal catalogo», acceso).
          let daCatalogo = 0;
          if (scelti.length < n && await ripiegoTorneiAcceso(txn)) {
            const altri = await catalogoTornei(txn, new Set([...via, ...scelti.map((v) => v.id)]), n - scelti.length, lingue);
            daCatalogo = altri.length; scelti.push(...altri);
            if (altri.length) await txn.put(CHIAVE_RECENTI_TORNEI, [...((await txn.get(CHIAVE_RECENTI_TORNEI)) || []).filter((id) => !altri.some((v) => v.id === id)), ...altri.map((v) => v.id)].slice(-RECENTI_TORNEI));
          }
          if (scelti.length < min) return { enigmi: [], mancano: min - scelti.length };
          for (const id of elenco("libera")) await txn.delete("tu:" + id);
          for (const v of scelti.slice(0, scelti.length - daCatalogo)) await txn.put("tu:" + v.id, { t: new Date(ora).toISOString() });
          const esito = { enigmi: scelti.map(perTorneo), ...(daCatalogo ? { daCatalogo } : {}) };
          if (chiaveFinale) await txn.put(chiaveFinale, esito);
          return esito;
        }));
      }
      const adatto = (v) => (lingue ? copre(v, lingue) : internazionale(v)) && !via.has(v.id);
      const tutti = percorsi.weekend.map(id => base.get(id)).filter(adatto);
      for (const [k, r] of await st.list({ prefix: "ris:" })) {
        if (r.dest !== "torneo-party") continue;
        const v = testoRiservato(await st.get(chiaveQ(k.slice(4))));
        if (enigmaValido(v) && !soluzioneClassica(v) && adatto(v)) tutti.push(v);
      }
      // tra amici entrano anche gli enigmi approvati che ci sono solo in alcune lingue, se bastano a chi gioca
      if (lingue && await parzialiAccesi(st)) {
        const gia = new Set(tutti.map((v) => v.id));
        for (const v of await candidatiCatalogoTornei(st, via, lingue)) if (!gia.has(v.id) && String(v.id).startsWith("aehtra-")) tutti.push(v);
      }
      for (let i = tutti.length - 1; i > 0; i--) { const j = crypto.getRandomValues(new Uint32Array(1))[0] % (i + 1); [tutti[i], tutti[j]] = [tutti[j], tutti[i]]; }
      return R({ enigmi: tutti.slice(0, n).map(perTorneo) });
    }
    // ---- admin espansioni
    case "tornei-pool": {
      let tot = 0, usati = 0;
      for (const [k, r] of await st.list({ prefix: "ris:" })) if (r && r.dest === "tornei") {
        const id = k.slice(4), v = await st.get(chiaveQ(id));
        if (!enigmaValido(v) || soluzioneClassica(v)) continue;
        tot++; if (await st.get("tu:" + id)) usati++;
      }
      const ripiego = await ripiegoTorneiAcceso(st);
      return R({ riservati: tot, usati, liberi: tot - usati, ripiegoCatalogo: ripiego, catalogo: (await candidatiCatalogoTornei(st, new Set())).length });
    }
    case "espansioni-admin": return R({ catalogoRevisionato: !!(await st.get('editoriale:catalogo-2026-12')), disponibili: (await disponibili(st)).pacchetti, enigmiLiberi: (await disponibili(st)).enigmiLiberi, pacchetti: await elencoAdmin(st),
      auto: !!((await st.get("cfg:espansioni")) || {}).auto, pubblicaDaSola: ((await st.get("cfg:espansioni")) || {}).pubblicaDaSola !== false, taglie: TAGLIE, prezzi: PREZZI_ESPANSIONI });
    case "espansioni-genera": return R(await generaBozza(st, String(b.taglia || ""), chi, ora));
    case "espansione-crea": return R(await crea(st, b, chi, ora));
    case "avventura-enigma-modifica": return R(await Avventure.modificaEnigma(st, b, chi, ora));
    case "avventura-importa": return R(await Avventure.importaProgetto(st, b.progetto, chi, ora));
    case "avventura-anteprima": {
      const id = String(b.id || u.searchParams.get("id") || "");
      const p = await st.get("pk:" + id);
      if (!p?.avventura) return R({ errore: "Avventura non trovata.", status: 404 });
      const c = await contenuto(st, id);
      const stati = {};
      for (const eid of p.enigmi) stati[eid] = (await st.get(chiaveQ(eid)))?.stato || "mancante";
      return R({ pacchetto: p, ...c, stati });
    }
    case "espansione-chiedi-aethra": return R(await chiediAethra(st, String(b.id || ""), b.quanti, chi));
    case "crea-ora-chiedi": { // «Crea enigmi ora» dal pannello admin: il pod la prende entro 10 minuti
      const att = await st.get("cro:richiesta");
      if (att && att.stato !== "fatta" && (ora - Date.parse(att.t)) < 3 * 3600e3) return R({ errore: "C'è già una richiesta in corso: aspetta che il pod la finisca.", status: 409 });
      if (!(Math.floor(+b.quanti) >= 1)) return R({ errore: "Indica quanti enigmi.", status: 400 });
      const quanti = Math.min(60, Math.floor(+b.quanti));
      const destinazione = ["auto", "gratis", "espansione"].includes(b.destinazione) ? b.destinazione : "auto";
      let espansione = null;
      if (destinazione === "espansione") {
        const p = await st.get("pk:" + String(b.espansione || ""));
        if (!p || p.stato !== "bozza") return R({ errore: "Scegli un'espansione ancora in preparazione.", status: 400 });
        espansione = p.id;
      }
      const r = { id: "cro-" + ora.toString(36), t: new Date(ora).toISOString(), stato: "in_attesa", quanti, destinazione, chi,
        ...(b.categoria ? { categoria: String(b.categoria).slice(0, 60) } : {}), ...(b.sottocategoria ? { sottocategoria: String(b.sottocategoria).slice(0, 80) } : {}), ...(espansione ? { espansione } : {}) };
      await st.put("cro:richiesta", r);
      return R({ ok: true, richiesta: r });
    }
    case "crea-ora-stato": return R({ richiesta: (await st.get("cro:richiesta")) || null });
    case "crea-ora-prendi": { // il pod: la consegna una volta sola
      const r = await st.get("cro:richiesta");
      if (!r || r.stato !== "in_attesa") return R({ richiesta: null });
      r.stato = "consegnata"; r.consegnata = new Date(ora).toISOString();
      await st.put("cro:richiesta", r);
      return R({ richiesta: r });
    }
    case "crea-ora-fatto": {
      const r = await st.get("cro:richiesta");
      if (r && r.id === String(b.fatto || "")) { r.stato = "fatta"; r.creati = Math.max(0, Math.floor(+b.creati || 0)); r.finita = new Date(ora).toISOString(); await st.put("cro:richiesta", r); }
      return R({ ok: true });
    }
    // Mira per i giocatori (chat, «Chiedi a Mira», «Monete e Plus»): spenta | monete | soldi, deciso dall'admin
    case "surrexi-giocatori-stato": return R({ servizi: { chat: "spenta", plus: "spenta", ...((await st.get("cfg:surrexi-giocatori")) || {}) } });
    case "surrexi-giocatori": {
      const prima = { chat: "spenta", plus: "spenta", ...((await st.get("cfg:surrexi-giocatori")) || {}) };
      const v = { ...prima, t: iso(ora), chi };
      // «Creazioni» (Enigma infinito, «Fai scrivere un caso» del Detective): visibili ai giocatori solo se Mira le fa davvero (8/12/2026)
      if (b.creazioni != null) v.creazioni = b.creazioni === true;
      for (const k of ["chat", "plus"]) if (b[k] != null) {
        if (!MODI_SURREXI.includes(b[k])) return R({ errore: "Scelta non valida.", status: 400 });
        v[k] = b[k];
      }
      await st.put("cfg:surrexi-giocatori", v);
      return R({ ok: true, servizi: v });
    }
    case "aethra-servizio-stato": { const v = (await st.get("cfg:aethra-fuori")) || { fuori: false, messaggio: "" }; return R({ servizio: { ...v, messaggio: conNomeMira(v.messaggio) } }); }
    case "aethra-servizio": { // interruttore «Mira fuori servizio» per i giocatori (la chat dell'admin con Mira resta libera)
      const fuori = !!b.fuori;
      const messaggio = String(b.messaggio || "").trim().slice(0, 200) || "Mira è fuori servizio per un po'. I tuoi messaggi non vengono consumati: riprova più tardi.";
      const v = { fuori, messaggio: fuori ? messaggio : "", t: new Date(ora).toISOString(), chi };
      await st.put("cfg:aethra-fuori", v);
      return R({ ok: true, servizio: v });
    }
    case "espansioni-richieste": return R({ richieste: await richiestePod(st), aperte: await aperte(st) });
    case "espansioni-pubblica-da-sola": { const c = (await st.get("cfg:espansioni")) || {}; c.pubblicaDaSola = !!b.si; await st.put("cfg:espansioni", c); return R({ ok: true, pubblicaDaSola: c.pubblicaDaSola }); }
    case "espansione-aggiungi": { // enigmi già riservati alle espansioni (pool libero) messi in un'espansione
      const ids = (Array.isArray(b.enigmi) ? b.enigmi : [b.enigma]).map(String).filter(Boolean).slice(0, 20);
      return R(await st.transaction(async (txn) => {
        let ult = null;
        for (const eid of ids) {
          const k = chiaveQ(eid), v = k && (await txn.get(k)), r = await txn.get("ris:" + eid);
          if (!v || v.stato !== "ok" || !r || r.dest !== "espansioni") return { errore: `L'enigma ${eid} non è approvato per le espansioni.`, status: 409 };
          ult = await aggiungiTxn(txn, String(b.id || ""), eid, chi);
          if (ult.errore) return ult;
        }
        return ult || { errore: "Nessun enigma.", status: 400 };
      }));
    }
    case "espansione-modifica": return R(await modifica(st, String(b.id || ""), b, chi));
    case "espansione-pubblica": return R(await pubblica(st, String(b.id || ""), chi));
    case "espansione-ritira": return R(await ritira(st, String(b.id || ""), chi, b.motivo));
    // 13/12: si conserva «pubblicaDaSola» (prima accendere/spegnere le bozze automatiche la rimetteva accesa)
    case "espansioni-auto": { const c = { ...((await st.get("cfg:espansioni")) || {}), auto: !!b.auto, da: chi, t: new Date(ora).toISOString() }; await st.put("cfg:espansioni", c); return R({ ok: true, ...c }); }
    // Interruttori del pannello admin (eco/interruttori.js): legge e cambia quelli salvati nella Raccolta
    case "interruttori": return Interruttori.nelDO(st, "raccolta", req, b, ora);
    // ---- parole sconosciute (refusi 5)
    case "parole-segnala": return R(await Parole.segnala(st, b, ora));
    case "parole-sconosciute": return R(await Parole.elenco(st, Math.max(1, +(u.searchParams.get("min") || Parole.SOGLIA_GIOCATORI)), u.searchParams.get("stato") || "nuova"));
    case "parola-esito": return R(await Parole.decidi(st, b, chi, ora));
    case "parole-extra": return R(await Parole.extra(st));
    // ---- proposte
    case "proponi": return R(await proponi(st, b, ora));
    case "proposte": return R(await elencoProposte(st, u.searchParams.get("filtro") || "in_attesa_admin"));
    case "proposta-decidi": {
      const r = await decidi(rac, String(b.id || ""), b, chi, ora);
      if (r.ok && r.primaVolta && b.azione === "approva") await premioAutore(rac, token, r.enigma);
      return R(r);
    }
    case "proposte-mie": return R({ proposte: await mieProposte(st, String(u.searchParams.get("autore") || "")) });
    case "proposta-ritira": return R(await annullaDaAutore(st, String(b.id || ""), String(b.autoreId || ""), ora));
  }
  return Response.json({ errore: "non trovato" }, { status: 404 });
}

// +50 monete all'autore di una proposta approvata: stesso regalo di sempre
export async function premioAutore(rac, token, v) {
  if (!v || !v.autore) return;
  try {
    await rac.env.UTENTI.get(rac.env.UTENTI.idFromName("utenti")).fetch(new Request("https://x/api/acc/admin-regalo", { method: "POST", headers: { "x-admin": token },
      body: JSON.stringify({ nick: v.autore, monete: 50, chiave: "premio-proposta:" + v.id, messaggio: `Il tuo enigma «${v.parola}» è stato approvato ed entra nel gioco: +50 monete!` }) }));
  } catch (e) {}
}
export { TAGLIE as TAGLIE_ESP };

// Salva le schede preparate (scheda madre, 6 lingue, etichetta, semaforo) dentro la proposta
export async function salvaSchede(st, id, schede) {
  const k = chiaveP(id);
  if (!k) return;
  const p = await st.get(k);
  if (!p || p.stato !== "in_attesa_admin") return;
  p.schede = schede; p.storia = [...p.storia, { t: new Date().toISOString(), azione: "preparata in 6 lingue", da: "server" }];
  await st.put(k, p);
}