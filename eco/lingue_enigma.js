// In quali lingue esiste davvero un enigma (25/12/2026, Andrei: «se gli enigmi sono solo in 4 lingue, compaiono solo
// per quelle 4 lingue»). Unico posto dove lo si decide sul server: duelli, stanze, tornei, sfide e pannello.
//
// `parola`, `indizi` e `forme` in cima alla scheda sono scritti nella lingua di base: `lingua` se c'è, altrimenti
// l'italiano (tutti gli enigmi fino al 24/12/2026). Le altre stanno in `lingue`. Un enigma senza italiano ha
// `lingua: "en"` e `parolaIt` con il concetto in italiano, che serve solo a non fare doppioni.
export const LINGUE = ["it", "en", "es", "pt", "fr", "de"];
/** Interruttore admin «Enigmi anche solo in alcune lingue» (nella Raccolta; acceso di base). */
export const CHIAVE_PARZIALI = "cfg:enigmi-lingue:v1";
export const parzialiAccesi = async (st) => (await st.get(CHIAVE_PARZIALI))?.attivo !== false;

const pieno = (x) => typeof x === "string" && x.trim().length > 0;
const testi = (accettate, indizi, minimo) => Array.isArray(accettate) && accettate.some(pieno) && Array.isArray(indizi) && indizi.filter(pieno).length >= minimo;

export const baseDi = (e) => (LINGUE.includes(e?.lingua) ? e.lingua : "it");

/** Ha soluzione e almeno [minimo] indizi in quella lingua? Non guarda l'etichetta. */
export function haLingua(e, l, minimo = 3) {
  if (!e) return false;
  if (l === baseDi(e) && testi([e.parola], e.indizi, minimo)) return true;
  const x = e.lingue?.[l];
  return testi(x?.accettate, x?.indizi, minimo);
}

/** Le lingue in cui si può giocare: quelle che ha, o la sola dell'etichetta («Solo portoghese»). */
export function lingueDi(e, minimo = 3) {
  const una = e?.portata && e.portata !== "internazionale" ? e.portata : null;
  return LINGUE.filter((l) => (!una || l === una) && haLingua(e, l, minimo));
}

/** Tutti i giocatori, ognuno nella sua lingua, possono giocare questo enigma? */
export function copre(e, lingue, minimo = 5) {
  const ci = lingueDi(e, minimo);
  return lingue.every((l) => ci.includes(l));
}

/** La parola in italiano, chiave comune contro i doppioni. Senza italiano: il concetto, o la parola con la sua lingua. */
export function parolaComune(e) {
  const x = baseDi(e) === "it" ? e.parola : e.lingue?.it?.accettate?.[0] || e.parolaIt || baseDi(e) + ":" + e.parola;
  return String(x || "").trim().toLowerCase();
}
