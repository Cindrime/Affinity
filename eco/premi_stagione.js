// Premi della stagione mensile (chiudiStagione in worker.js): stessi numeri di sempre come predefiniti,
// ora regolabili dal pannello e con interruttore (14/12/2026). Spento = il mese si chiude senza premi.
export const CHIAVE_STAGIONE = "cfg:stagione-premi:v1";
export const BASE_STAGIONE = { version: 1, campione: 1000, elite: 400, stella: 100, finoAElite: 10, finoA: 100 };

const intero = (v, min, max, def) => Number.isSafeInteger(v) && v >= min && v <= max ? v : def;

export async function configStagione(st) {
  const c = (await st.get(CHIAVE_STAGIONE)) || {};
  const b = BASE_STAGIONE;
  const finoA = intero(c.finoA, 1, 1000, b.finoA);
  return {
    attivo: c.attivo !== false,
    campione: intero(c.campione, 0, 100000, b.campione),
    elite: intero(c.elite, 0, 100000, b.elite),
    stella: intero(c.stella, 0, 100000, b.stella),
    finoAElite: Math.min(finoA, intero(c.finoAElite, 1, 1000, b.finoAElite)),
    finoA,
  };
}

// posizione = 0 per il primo. Restituisce null oltre l'ultimo posto premiato.
export function premioStagione(cfg, posizione) {
  if (posizione >= cfg.finoA) return null;
  if (posizione === 0) return { oggetto: "stagione_campione", monete: cfg.campione, nome: "Campione" };
  if (posizione < cfg.finoAElite) return { oggetto: "stagione_elite", monete: cfg.elite, nome: "Élite" };
  return { oggetto: "stagione_stella", monete: cfg.stella, nome: "Stella" };
}
