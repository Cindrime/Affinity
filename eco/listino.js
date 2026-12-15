// Prezzi e premi in monete decisi dal pannello admin (15/12/2026), senza una nuova build.
// Un solo posto per Andrei: Aspetto › Home e avvisi › Prezzi. Il valore si salva nel manifesto (regola «listino»,
// così l'app mostra i numeri giusti) e una copia va nel Durable Object Utenti (cfg:listino), che controlla le monete.
// Voci non toccate = valori di config.js.
import * as C from "./config.js";

/** Prezzi della scheda Aiuti del negozio (voce di spesa → prezzo di base). */
export const PREZZI = { ...C.PREZZI_AIUTI };
/** Premi fissi che si possono cambiare (voce → monete di base). Video e accesso hanno i loro pannelli. */
export const PREMI = Object.fromEntries(Object.entries(C.VOCI)
  .filter(([k, v]) => v.tipo === "fisso" && k !== "video")
  .map(([k, v]) => [k, v.monete]));
export const LIMITI = { prezzo: [1, C.SPESA_MAX], premio: [0, 1000] };

const intero = (x, [min, max]) => (Number.isInteger(x) && x >= min && x <= max ? x : null);

/** Tiene solo voci conosciute con numeri interi nei limiti; null se non resta niente o il formato è sbagliato. */
export function pulisciListino(v) {
  if (!v || typeof v !== "object" || Array.isArray(v)) return null;
  const out = { prezzi: {}, premi: {} };
  for (const [k, x] of Object.entries(v.prezzi || {})) if (k in PREZZI && intero(x, LIMITI.prezzo) != null) out.prezzi[k] = x;
  for (const [k, x] of Object.entries(v.premi || {})) if (k in PREMI && intero(x, LIMITI.premio) != null) out.premi[k] = x;
  return out;
}

/** Prezzo che il server accetta per una spesa del negozio (undefined = spesa senza listino). */
export function prezzoSpesa(listino, voce) {
  const x = listino?.prezzi?.[voce];
  return Number.isInteger(x) ? x : C.PREZZI_AIUTI[voce];
}

/** La regola di una voce di guadagno con il premio deciso dall'admin (solo voci fisse). */
export function regolaVoce(listino, voce, regola) {
  const x = listino?.premi?.[voce];
  return regola && regola.tipo === "fisso" && Number.isInteger(x) ? { ...regola, monete: x } : regola;
}
