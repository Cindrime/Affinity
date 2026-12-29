// Correzioni di enigmi già in coda o approvati (29/12/2026): strumenti/mira_import/correzioni/<file>.json =
// [{ id, parola, primo, accettate?: { en: { prima, dopo } }, testi?: [{ lingua, campo, indice, prima, dopo }], categoria?: { prima, dopo } }].
// Si tocca solo ciò che è ancora com'era: se l'admin ha già cambiato una frase o la categoria resta la sua versione, e le
// risposte accettate che ha aggiunto lui non si perdono. Lo stato (da approvare, approvato, scartato) non cambia mai.
import { baseDi } from "./lingue_enigma.js";
import { chiaveQ } from "./traduzioni_enigmi.js";

const uguali = (a, b) => JSON.stringify(a) === JSON.stringify(b);

/** Applica una correzione a un enigma: { enigma, cambi } oppure { motivo } se l'enigma non è quello atteso. */
export function correggi(v, c) {
  if (!v) return { motivo: "enigma non trovato" };
  if (v.parola !== c.parola) return { motivo: "la parola non corrisponde" };
  const e = structuredClone(v), base = baseDi(e);
  let cambi = 0;
  for (const [l, a] of Object.entries(c.accettate || {})) {
    const nuove = (ora) => uguali(ora, a.prima) ? a.dopo : [...new Set([...ora, ...a.dopo])];
    const x = e.lingue?.[l];
    if (x && Array.isArray(x.accettate)) { const n = nuove(x.accettate); if (!uguali(n, x.accettate)) { x.accettate = n; cambi++; } }
    if (l === base) { const ora = Array.isArray(e.forme) ? e.forme : [e.parola], n = nuove(ora); if (!uguali(n, ora)) { e.forme = n; cambi++; } }
  }
  for (const t of c.testi || []) {
    for (const x of [e.lingue?.[t.lingua], t.lingua === base ? e : null])
      if (x && Array.isArray(x[t.campo]) && x[t.campo][t.indice] === t.prima) { x[t.campo][t.indice] = t.dopo; cambi++; }
  }
  if (c.categoria && e.categoria === c.categoria.prima) {
    if (uguali(e.temi, [e.categoria])) e.temi = [c.categoria.dopo];
    e.categoria = c.categoria.dopo; cambi++;
  }
  return { enigma: e, cambi };
}

/** Al massimo 200 per volta. Rifarlo non cambia niente. */
export async function applicaCorrezioni(st, arr) {
  let corretti = 0, uguale = 0; const saltati = [];
  for (const c of (Array.isArray(arr) ? arr : []).slice(0, 200)) {
    const k = chiaveQ(c && c.id), r = correggi(k ? await st.get(k) : null, c || {});
    if (r.motivo) saltati.push({ id: String((c && c.id) || ""), motivo: r.motivo });
    else if (r.cambi) { await st.put(k, r.enigma); corretti++; } else uguale++;
  }
  if (corretti) await st.put("qVersione", ((await st.get("qVersione")) || 0) + 1);
  return { corretti, uguale, saltati };
}
