// Saghe del Detective (9/12/2026): più casi collegati, da giocare in ordine (episodio 1, 2, 3…).
// Ogni saga è un file in eco/saghe/ con tutti gli episodi nelle 6 lingue (dentro il Worker, non servito al pubblico: ha le soluzioni). Il pannello admin
// la carica da sola come casi «nuovi» (da approvare): finché Andrei non approva, nessun giocatore la vede.
// Ai giocatori un episodio arriva solo se anche quello prima è approvato (sblocco in sequenza dal server).
import { LINGUE_CASI, motivoTraduzioneNonValida, soloTesto } from "./casi_lingue.js";
import corvoJson from "./saghe/eredita-del-corvo.json" with { type: "json" };
import misteriJson from "./saghe/misteri-dicembre.json" with { type: "json" };
import {leggiDati} from './versioni_dati.js';
const corvo = leggiDati('eco/saghe/eredita-del-corvo.json', corvoJson, null);
const misteri = leggiDati('eco/saghe/misteri-dicembre.json', misteriJson, null);


export const SAGHE = [corvo, misteri].filter(Boolean);

const t = (v, n) => String(v == null ? "" : v).replace(/[<>\u0000-\u001f]/g, " ").replace(/\s+/g, " ").trim().slice(0, n);

// «Mistero» (9/12/2026): un caso senza colpevole. Alla fine si sceglie la spiegazione giusta
// (una sola vera tra 3 e 4) e poi si legge l'epilogo. Le app vecchie non li ricevono.
export function pulisciMistero(x) {
  if (!x || x.tipo !== "mistero") return {};
  const spiegazioni = (Array.isArray(x.spiegazioni) ? x.spiegazioni : []).slice(0, 4)
    .map((s) => ({ testo: t(s && s.testo, 200), vera: !!(s && s.vera === true) })).filter((s) => s.testo);
  if (spiegazioni.length < 3 || spiegazioni.filter((s) => s.vera).length !== 1) return { tipo: "rotto" };
  return { tipo: "mistero", domanda: t(x.domanda, 200), spiegazioni, epilogo: t(x.epilogo, 1200) };
}

// Solo i tipi di caso che l'app sa giocare: i misteri a chi manda ?tipi=mistero.
export function soloTipiNoti(casi, tipi) {
  const sa = new Set(String(tipi || "").split(",").map((x) => x.trim()));
  return casi.filter((c) => !c.tipo || sa.has(c.tipo));
}

// Il campo «saga» di un caso: a che saga appartiene, che episodio è, e il riassunto finale (solo dopo l'accusa).
export function pulisciSaga(x) {
  if (!x || typeof x !== "object") return null;
  const id = t(x.id, 40).toLowerCase().replace(/[^a-z0-9-]/g, ""), episodio = Math.floor(+x.episodio || 0);
  if (!id || episodio < 1 || episodio > 50) return null;
  return { id, episodio, totale: Math.max(episodio, Math.min(50, Math.floor(+x.totale || 0))), titolo: t(x.titolo, 80), epilogo: t(x.epilogo, 1200) };
}

// Carica nel magazzino dei casi gli episodi che mancano (stato «nuovo»). Si può chiamare tante volte:
// un episodio già caricato non si tocca più, a meno che nel file abbia una «versione» più alta (revisione):
// allora si riscrive lo stesso caso (stesso id) e torna «nuovo», anche se era già approvato o scartato.
export async function importaSaga(st, saga, pulisciCaso) {
  const esiti = [];
  if (!saga || !Array.isArray(saga.episodi)) return esiti;
  const totale = saga.episodi.length;
  for (const e of saga.episodi) {
    const chiaveSaga = "gsaga:" + saga.id + ":" + e.episodio;
    const versione = Math.max(1, Math.floor(+e.versione || 1)), chiaveVersione = "gsagav:" + saga.id + ":" + e.episodio;
    const gia = await st.get(chiaveSaga);
    // versione nuova di un episodio già caricato (revisione): si riscrive lo stesso caso e torna «da approvare»
    if (gia && versione <= ((await st.get(chiaveVersione)) || 1)) continue;
    const it = e.lingue && e.lingue.it;
    // una «raccolta» è un gruppo di casi singoli (non una saga): niente episodi né sblocco in sequenza
    const meta = (l) => (saga.raccolta ? undefined : { id: saga.id, episodio: e.episodio, totale, ...((e.lingue[l] || {}).saga || {}) });
    const base = it && pulisciCaso({ ...it, tema: (saga.titolo && saga.titolo.it) || saga.id, saga: meta("it") });
    if (!base) { esiti.push({ episodio: e.episodio, salvato: false, motivo: "episodio italiano non valido" }); continue; }
    const lingue = {}, scartate = {};
    for (const l of LINGUE_CASI) {
      if (l === "it" || !e.lingue[l]) continue;
      const c = pulisciCaso({ ...e.lingue[l], tema: base.tema, saga: meta(l) });
      const motivo = motivoTraduzioneNonValida(base, c);
      if (motivo) scartate[l] = motivo; else lingue[l] = soloTesto(c);
    }
    const ora = new Date().toISOString();
    const vecchio = gia && (await st.get("gc:" + String(gia).replace(/^caso-/, "").padStart(7, "0")));
    if (vecchio) {
      // stesso id (stessa copertina, stesso «già letto»): cambia solo il testo, e Andrei lo rivede prima che torni live
      const storia = [...(vecchio.storia || []), { quando: ora, cosa: "revisione " + versione, statoPrima: vecchio.stato }].slice(-20);
      await st.put("gc:" + String(gia).replace(/^caso-/, "").padStart(7, "0"), { ...vecchio, ...base, id: gia, stato: "nuovo", rivisto: ora, versione, storia, lingue });
      if (vecchio.titolo && vecchio.titolo !== base.titolo) await st.delete("gcd:" + vecchio.titolo.toLowerCase());
      await st.put("gcd:" + base.titolo.toLowerCase(), 1);
      await st.put(chiaveVersione, versione);
      esiti.push({ episodio: e.episodio, id: gia, salvato: true, versione, lingue: Object.keys(lingue), ...(Object.keys(scartate).length ? { scartate } : {}) });
      continue;
    }
    let n = (await st.get("gcN")) || 0; n++;
    const id = "caso-" + n;
    await st.put("gc:" + String(n).padStart(7, "0"), { ...base, id, stato: "nuovo", creato: ora, autore: "saga", versione, lingue });
    await st.put("gcN", n);
    await st.put("gcd:" + base.titolo.toLowerCase(), 1);
    await st.put(chiaveSaga, id);
    await st.put(chiaveVersione, versione);
    esiti.push({ episodio: e.episodio, id, salvato: true, lingue: Object.keys(lingue), ...(Object.keys(scartate).length ? { scartate } : {}) });
  }
  return esiti;
}

// Ai giocatori: un episodio solo se tutti quelli prima della stessa saga sono approvati, e in ordine di episodio.
export function sbloccoInSequenza(approvati) {
  const visti = {};
  for (const c of approvati) if (c.saga) (visti[c.saga.id] ||= new Set()).add(c.saga.episodio);
  const ok = (c) => { if (!c.saga) return true; for (let i = 1; i < c.saga.episodio; i++) if (!visti[c.saga.id].has(i)) return false; return true; };
  const tenuti = approvati.filter(ok);
  // gli episodi di una saga uno dopo l'altro, al posto del primo episodio (gli altri casi restano dove sono)
  const out = [];
  for (const c of tenuti) {
    if (!c.saga) { out.push(c); continue; }
    if (out.some((x) => x.saga && x.saga.id === c.saga.id)) continue;
    out.push(...tenuti.filter((x) => x.saga && x.saga.id === c.saga.id).sort((a, b) => a.saga.episodio - b.saga.episodio));
  }
  return out;
}
