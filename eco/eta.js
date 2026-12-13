// Fascia d'età dei giocatori (13/12/2026, richiesta di Andrei: «sapere l'età dei giocatori»).
//
// Si chiede SOLO una fascia (mai data né anno di nascita), una volta, dopo la 3ª partita, se l'interruttore
// admin «Domanda sull'età» (funzioni.domanda_eta) è acceso. Serve per il tono dei coach (Loki più morbido
// con i minorenni), la difficoltà consigliata e i conteggi del pannello admin. MAI per pubblicità o profilazione.
//
// Privacy:
//  - «sotto14»: sul server non si salva nulla legato all'account (in Italia il consenso al trattamento dei
//    dati dei minori di 14 anni spetta ai genitori, art. 2-quinquies Codice privacy). La fascia resta solo
//    sul telefono; qui arriva soltanto +1/-1 per un contatore anonimo, senza id né indirizzo salvati.
//  - le altre fasce stanno nel record dell'account (u:<id>.eta = {f, t}) e se ne vanno con l'account.
//  - il pannello admin vede SOLO conteggi per fascia, mai la fascia di un singolo giocatore.

export const FASCE = [
  { id: "sotto14", nome: "Sotto i 14 anni" },
  { id: "14-17", nome: "14-17 anni" },
  { id: "18-24", nome: "18-24 anni" },
  { id: "25-34", nome: "25-34 anni" },
  { id: "35-44", nome: "35-44 anni" },
  { id: "45+", nome: "45 anni e più" },
  { id: "nd", nome: "Preferisce non dirlo" },
];

/** Fasce che si possono salvare sull'account (tutte tranne «sotto14»). */
export const FASCE_ACCOUNT = new Set(FASCE.map((f) => f.id).filter((f) => f !== "sotto14"));

const CHIAVE_ANONIMI = "eta-anon";

/**
 * Rotta /api/acc/eta (con o senza sessione).
 * POST {fascia?, conta?}:
 *   - conta = +1/-1: contatore anonimo di chi ha scelto «sotto14» su quel telefono (anche ospiti);
 *   - fascia (solo con sessione): una di FASCE_ACCOUNT la salva sull'account; «sotto14», null o
 *     qualunque altro valore la CANCELLA dall'account.
 * GET (o POST senza fascia): restituisce la fascia salvata sull'account, se c'è.
 */
export async function rotta(st, s, b = {}, metodo = "POST") {
  if (metodo === "POST") {
    const conta = Math.round(+b.conta || 0);
    if (conta === 1 || conta === -1) {
      const a = (await st.get(CHIAVE_ANONIMI)) || { sotto14: 0 };
      a.sotto14 = Math.max(0, (+a.sotto14 || 0) + conta);
      await st.put(CHIAVE_ANONIMI, a);
    }
  }
  if (!s) return { ok: true, fascia: null };
  const k = "u:" + s.id, u = await st.get(k);
  if (!u) return { ok: true, fascia: null };
  if (metodo === "POST" && Object.prototype.hasOwnProperty.call(b, "fascia")) {
    const f = String(b.fascia ?? "");
    if (FASCE_ACCOUNT.has(f)) {
      if (!u.eta || u.eta.f !== f) { u.eta = { f, t: new Date().toISOString().slice(0, 10) }; await st.put(k, u); }
    } else if (u.eta) {
      delete u.eta;
      await st.put(k, u);
    }
    if (s.u) { if (u.eta) s.u.eta = u.eta; else delete s.u.eta; }
  }
  return { ok: true, fascia: u.eta ? u.eta.f : null };
}

/** Conteggi per fascia per il pannello admin (Numeri): nessun nome, nessun id. */
export async function statistiche(st) {
  const conti = Object.fromEntries(FASCE.map((f) => [f.id, 0]));
  let registrati = 0, sconosciuta = 0;
  for (const [, v] of await st.list({ prefix: "u:" })) {
    registrati++;
    const f = v && v.eta && v.eta.f;
    if (f && FASCE_ACCOUNT.has(f)) conti[f]++; else sconosciuta++;
  }
  const anonimi = +((await st.get(CHIAVE_ANONIMI)) || {}).sotto14 || 0;
  conti.sotto14 = anonimi;
  const risposte = Object.values(conti).reduce((a, n) => a + n, 0);
  const minorenni = conti.sotto14 + conti["14-17"];
  return {
    fasce: FASCE.map((f) => ({ ...f, n: conti[f.id] })),
    registrati, sconosciuta, risposte, minorenni,
    nota: "«Sotto i 14 anni» è un conteggio anonimo per telefono (anche ospiti), non legato agli account.",
  };
}
