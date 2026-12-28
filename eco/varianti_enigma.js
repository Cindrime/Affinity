// Stessa parola, indizi diversi (28/12/2026, Andrei: «i doppioni se hanno indizi diversi vanno bene»).
// Un enigma è un doppione solo se, in una lingua che hanno tutti e due, almeno 3 indizi su 5 sono uguali o quasi.
// La stessa regola è nell'app: packages/motore_gioco/lib/src/varianti.dart.
import { LINGUE, baseDi } from "./lingue_enigma.js";

const parole = (t) => new Set((String(t || "").toLowerCase().normalize("NFD").replace(/\p{M}/gu, "").match(/[\p{L}\p{N}]+/gu) || []).filter((p) => p.length > 3));
const piatto = (t) => String(t || "").toLowerCase().replace(/[^\p{L}\p{N}]+/gu, " ").trim();

/** Due indizi dicono la stessa cosa con (quasi) le stesse parole? */
export function indizioSimile(a, b) {
  if (piatto(a) === piatto(b)) return true;
  const x = parole(a), y = parole(b);
  if (!x.size || !y.size) return false;
  let comuni = 0; for (const p of x) if (y.has(p)) comuni++;
  return comuni / (x.size + y.size - comuni) >= 0.6;
}

const indiziIn = (e, l) => {
  const i = l === baseDi(e) && Array.isArray(e?.indizi) && e.indizi.length ? e.indizi : e?.lingue?.[l]?.indizi;
  return Array.isArray(i) ? i.filter((t) => typeof t === "string" && t.trim()).slice(0, 5) : [];
};

/** Due enigmi con la stessa parola sono lo stesso enigma? */
export function quasiUguali(a, b) {
  return LINGUE.some((l) => {
    const x = indiziIn(a, l), y = indiziIn(b, l);
    return x.length > 0 && y.length > 0 && x.filter((t) => y.some((u) => indizioSimile(t, u))).length >= Math.min(3, x.length, y.length);
  });
}
