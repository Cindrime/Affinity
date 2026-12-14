// Notifica di ritorno (14/12/2026, decisione del coordinatore con Andrei: «decidi tu»):
// a chi ha dato il consenso alle notifiche (token APNs registrato) e non apre il gioco da almeno
// `giorniAssenza` giorni, al massimo una notifica ogni `giorniTraInvii` giorni, solo di giorno nel suo fuso,
// con testo dal catalogo in sei lingue (eco/notifiche_ritorno.js). Spenta dall'interruttore «ritorno-push».
import { scegliNotificaRitorno } from "./notifiche_ritorno.js";
import { destinatari } from "./preferenze_5a.js";

export const CHIAVE_CFG = "cfg:ritorno-push:v1";
export const BASE = { version: 1, giorniAssenza: 3, giorniTraInvii: 3 };
const GIORNO = 86400000;

export async function configRitorno(st) {
  const c = await st.get(CHIAVE_CFG);
  const intero = (v, def) => Number.isSafeInteger(v) && v >= 1 && v <= 365 ? v : def;
  return {
    attivo: c?.attivo !== false,
    giorniAssenza: intero(c?.giorniAssenza, BASE.giorniAssenza),
    giorniTraInvii: intero(c?.giorniTraInvii, BASE.giorniTraInvii),
  };
}

async function ultimaAttivita(st, id, tokens) {
  const salvataggio = await st.get("d:" + id), rientro = await st.get("rientro:" + id);
  const quando = Date.parse(salvataggio?.quando);
  return Math.max(Number.isFinite(rientro) ? rientro : 0, Number.isFinite(quando) ? quando : 0,
    ...tokens.map(([, v]) => (Number.isFinite(v?.t) ? v.t : 0)));
}

/**
 * Un giro di controllo. `invia(token, titolo, testo)` manda una notifica a un telefono e risponde
 * `{ ok, rimuovi }` (rimuovi = token non più valido). Torna il numero di giocatori avvisati.
 */
export async function ritornoPush(st, { ora = Date.now(), invia, max = 200 } = {}) {
  const cfg = await configRitorno(st);
  if (!cfg.attivo || typeof invia !== "function") return { avvisati: 0, esaminati: 0 };
  const perUtente = new Map();
  for (const t of await destinatari(st, "ritorno")) {
    const id = t[1]?.id;
    if (typeof id === "string" && id) perUtente.set(id, (perUtente.get(id) || []).concat([t]));
  }
  let avvisati = 0, esaminati = 0;
  for (const [id, tokens] of perUtente) {
    if (avvisati >= max) break;
    esaminati++;
    const ultima = await ultimaAttivita(st, id, tokens);
    if (!ultima || ora - ultima < cfg.giorniAssenza * GIORNO) continue;
    const k = "ritorno-push:" + id, prima = await st.get(k);
    if (Number.isFinite(prima?.t) && ora - prima.t < cfg.giorniTraInvii * GIORNO) continue;
    const ultimo = tokens.slice().sort((a, b) => (b[1].t || 0) - (a[1].t || 0))[0][1];
    const scelta = scegliNotificaRitorno({
      attivo: true, consenso: true, registroCompleto: true,
      lingua: ["it", "en", "es", "fr", "de", "pt"].includes(ultimo.l) ? ultimo.l : "en", fuso: ultimo.fuso, adesso: ora,
      ultimoGiorno: prima?.giorno ?? null, segnali: { dailyDaFare: true }, inviiPerMotivo: prima?.invii,
    });
    if (!scelta) continue;
    const riservato = await st.transaction(async tx => {
      const adesso = await tx.get(k);
      if (Number.isFinite(adesso?.t) && ora - adesso.t < cfg.giorniTraInvii * GIORNO) return false;
      const motivo = scelta.id.split("-")[0];
      await tx.put(k, { giorno: scelta.giorno, t: ora, invii: { ...(adesso?.invii || {}), [motivo]: (adesso?.invii?.[motivo] || 0) + 1 } });
      return true;
    });
    if (!riservato) continue;
    let consegnata = false;
    for (const [chiave, v] of tokens) {
      const r = await invia(chiave.slice(3), scelta.titolo, scelta.messaggio);
      if (r?.rimuovi) await st.delete(chiave);
      if (r?.ok) consegnata = true;
    }
    if (consegnata) avvisati++;
    else if (prima) await st.put(k, prima); else await st.delete(k);
  }
  return { avvisati, esaminati };
}
