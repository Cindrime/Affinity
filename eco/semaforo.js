// Semaforo degli enigmi da approvare (dicembre 2026).
// Stesse regole di strumenti/revisione_enigmi/controlla.py e strumenti/mira/enigmi_v2.py:
//   rosso  = errore sicuro (parola nascosta o sua radice/traduzione, caratteri di altre lingue,
//            formule o simboli troppo presto, indizi mancanti)
//   giallo = dubbio da guardare (troppo lungo, senza punto, indizi che si somigliano, nomi propri presto,
//            voti negativi, troppo facile o difficile, mai indovinato dal solutore, fatti dubbi, proposta di un giocatore, segnalazioni aperte)
//   verde  = ha superato tutti i controlli automatici.
// Non controlla (serve una persona): verità dei fatti, genere grammaticale, scala di rivelazione.
//
// Un enigma può avere le 6 lingue in `lingue`: { it: { accettate: [...], indizi: [5] }, en: {...}, ... }.
// Senza `lingue` si controlla solo la lingua di base (parola + forme + indizi), di solito l'italiano.
// Una lingua che manca non è un errore (Andrei, 25/12/2026): l'enigma compare solo nelle lingue che ha. Si dice in `mancano`.
import { LINGUE, baseDi } from "./lingue_enigma.js";
export { LINGUE };
const MAX_PAROLE = 18;
const LETTERE = {
  it: "abcdefghijklmnopqrstuvwxyzàèéìíòóùú",
  en: "abcdefghijklmnopqrstuvwxyz",
  es: "abcdefghijklmnopqrstuvwxyzáéíóúüñ",
  pt: "abcdefghijklmnopqrstuvwxyzáâãàçéêíóôõú",
  fr: "abcdefghijklmnopqrstuvwxyzàâæçéèêëîïôœùûüÿ",
  de: "abcdefghijklmnopqrstuvwxyzäöüß",
};
const PUNT = new Set(" .,;:!?'’‘\"“”«»„‚-–—()…¿¡/%°ºª");
// Numeri e date sono ammessi, in lettere e in cifre (Andrei, 25/12/2026). Secoli e sovrani (XX, XIV) non sono formule
// né nomi propri; in inglese giorni e mesi hanno la maiuscola senza essere nomi propri.
const ROMANO = /^[IVXLCDM]+$/;
const GIORNI_MESI = new Set("monday tuesday wednesday thursday friday saturday sunday january february march april may june july august september october november december".split(" "));
const ARTICOLI = /^(il|lo|la|i|gli|le|l'|un|uno|una|un'|the|a|an|el|los|las|o|os|as|um|uma|les|une|der|die|das|ein|eine)\s+/;

export const NOMI_LINGUE = { it: "italiano", en: "inglese", es: "spagnolo", pt: "portoghese", fr: "francese", de: "tedesco" };

export function norm(s) {
  let t = String(s || "").toLowerCase().trim().normalize("NFD").replace(/\p{Mn}/gu, "");
  t = t.replace(/’/g, "'").replace(ARTICOLI, "");
  return t.replace(/[^a-z' -]/g, "").trim();
}
export const parole = (s) => String(s || "").match(/[\p{L}]+(?:['’-][\p{L}]+)*/gu) || [];
// Formule e simboli chimici: H2O, CO2, NaCl, e Fe/Cu in mezzo alla frase. Le lettere sole maiuscole (I, A, O, E, Y, U) non contano.
const FORMULA = /(?<![\p{L}\d])(?:[A-Z][a-z]?\d*){1,4}(?![\p{L}\d])/gu;
export function senzaFormule(s) {
  return String(s).replace(FORMULA, (g, pos) => (["I", "A", "O", "E", "Y", "U"].includes(g) || ROMANO.test(g) ? g : /\d/.test(g) || (g.length <= 2 && pos > 0) ? "" : g));
}
const L = "[\\p{L}]";
const GENERE = {
  it: new RegExp(`(?<!${L})(è|viene|sono|resta|può essere)\\s+(${L}+(at|ut|it)[oa])(?!${L})`, "iu"),
  es: new RegExp(`(?<!${L})(es|está|queda)\\s+(${L}+(ad|id)[oa])(?!${L})`, "iu"),
  pt: new RegExp(`(?<!${L})(é|está|fica)\\s+(${L}+(ad|id)[oa])(?!${L})`, "iu"),
  fr: /^(il|elle)\s(?!y(?![\p{L}])|existe|n'y|en existe|faut)/iu,
  de: /^(er)\s/iu,
};
const radice = (w) => { const x = norm(w); return x.length <= 5 ? x : x.slice(0, Math.max(5, x.length - 2)); };

/** Le parole accettate per una lingua (parola nascosta + forme). */
export function accettate(e, l) {
  const x = e.lingue && e.lingue[l];
  if (x && Array.isArray(x.accettate) && x.accettate.length) return x.accettate.map(String);
  if (l !== baseDi(e)) return [];
  return [e.parola, ...(Array.isArray(e.forme) ? e.forme : [])].filter(Boolean).map(String);
}
export function indiziDi(e, l) {
  const x = e.lingue && e.lingue[l];
  if (x && Array.isArray(x.indizi)) return x.indizi.map(String);
  return l === baseDi(e) ? (Array.isArray(e.indizi) ? e.indizi.map(String) : []) : [];
}

/**
 * Problemi di un solo indizio (indice da 0). Ogni problema: { grave: bool, testo }.
 * `traduzioni`: parole nascoste di tutte le lingue (normalizzate).
 */
export function controllaIndizio(s, i, l, proprie, traduzioni) {
  const out = [], rosso = (t) => out.push({ grave: true, testo: t }), giallo = (t) => out.push({ grave: false, testo: t });
  s = String(s || "");
  const radici = new Set(proprie.flatMap((w) => w.split(/\s+/)).filter((p) => norm(p).length > 3).map(radice));
  const corte = new Set(proprie.map(norm));
  const toks = parole(s).map(norm);
  if (toks.some((t) => corte.has(t) || [...radici].some((r) => t.startsWith(r) || (l === "de" && t.includes(r))))) rosso("contiene la parola nascosta o la sua radice");
  else if (toks.some((t) => traduzioni.has(t))) rosso("contiene la traduzione della parola nascosta in un'altra lingua");
  // Formule e simboli chimici (H2O, CO2, Fe) solo negli indizi 4 e 5 (scelta di Andrei, 6/12/2026). Numeri e date ovunque.
  const senza = senzaFormule(s);
  if (senza !== s && i < 3) rosso("formula o simbolo chimico troppo presto (ammessi solo negli indizi 4 e 5)");
  const lettere = LETTERE[l] || LETTERE.it;
  const strani = [...new Set([...s].filter((c) => !(lettere.includes(c.toLowerCase()) || PUNT.has(c) || /\d/.test(c))))];
  if (strani.length) rosso("caratteri estranei alla lingua: " + strani.join(" "));
  const n = parole(s).length;
  if (n > MAX_PAROLE) giallo(`troppo lungo: ${n} parole (massimo ${MAX_PAROLE})`);
  if (!/[.!?…]\s*$/.test(s)) giallo("manca il punto finale");
  if (/^\s*[\p{L}]+( [\p{L}]+)?\s*:/u.test(s)) giallo("inizia con un'etichetta seguita dai due punti");
  // Nomi di luogo o persona: ammessi solo negli indizi 4 e 5 (svelano troppo presto). In tedesco i nomi hanno sempre la maiuscola.
  if (l !== "de" && i < 3) {
    const maiusc = senza.trim().split(/(?<=[.!?…])\s+/).flatMap((f) => parole(f).slice(1)).filter((w) => /^\p{Lu}/u.test(w) && !ROMANO.test(w) && !(l === "en" && GIORNI_MESI.has(w.toLowerCase())));
    if (maiusc.length) giallo(`nome proprio troppo presto (${maiusc.join(", ")}): luoghi e persone solo negli indizi 4 e 5`);
  }
  // Genere che tradisce la risposta (controllo approssimativo, da rileggere): non sull'ultimo indizio.
  if (i < 4 && GENERE[l] && GENERE[l].test(s)) giallo("il genere grammaticale potrebbe tradire la risposta");
  return out;
}


/** Valuta un enigma: { colore: "verde"|"giallo"|"rosso", motivi: [testo], punteggio, perIndizio: {lingua: {i: [testo]}} }. */
export function valuta(e) {
  const rossi = [], gialli = [], perIndizio = {};
  const multi = !!(e.lingue && typeof e.lingue === "object" && Object.keys(e.lingue).length);
  const lingue = multi ? LINGUE.filter((l) => indiziDi(e, l).length) : [baseDi(e)];
  if (!lingue.length) rossi.push("non ha indizi in nessuna lingua");
  const traduzioni = new Set(lingue.flatMap((l) => accettate(e, l)).filter((w) => !/\s/.test(w)).map(norm));
  for (const l of lingue) {
    const ind = indiziDi(e, l), proprie = accettate(e, l), pre = multi ? l.toUpperCase() + " " : "";
    if (!ind.length) { rossi.push(`${pre}non ha indizi`); continue; }
    if (!proprie.length) rossi.push(`${pre}non ha la soluzione`);
    if (ind.length !== 5) rossi.push(`${pre}ha ${ind.length} indizi invece di 5`);
    ind.forEach((s, i) => {
      for (const p of controllaIndizio(s, i, l, proprie, traduzioni)) {
        (p.grave ? rossi : gialli).push(`${pre}indizio ${i + 1}: ${p.testo}`);
        ((perIndizio[l] ||= {})[i] ||= []).push(p.testo);
      }
    });
    // lo stesso fatto detto due volte: almeno 2 parole lunghe in comune e il 40% delle parole lunghe
    const lunghe = ind.map((x) => new Set(parole(x).filter((w) => w.length >= 5).map(norm)));
    for (let a = 0; a < lunghe.length; a++) for (let b = a + 1; b < lunghe.length; b++) {
      const comuni = [...lunghe[a]].filter((x) => lunghe[b].has(x)).length, unione = new Set([...lunghe[a], ...lunghe[b]]).size;
      if (comuni >= 2 && comuni / Math.max(1, unione) >= 0.4) gialli.push(`${pre}indizi ${a + 1} e ${b + 1} dicono quasi la stessa cosa`);
    }
    // acrostico: le iniziali degli indizi non devono comporre la parola
    const w = norm(proprie[0] || "");
    if (w.length >= 3 && norm(ind.map((s) => s.trim()[0] || "").join("")).includes(w.slice(0, 3))) gialli.push(`${pre}possibile acrostico con le iniziali degli indizi`);
  }
  // il solutore cieco di Mira non scarta (25/12/2026): dove non ha mai trovato la parola lo si dice qui
  const mai = e.solutore && typeof e.solutore === "object" ? lingue.filter((l) => e.solutore[l] === null) : [];
  if (mai.length) gialli.push(`il solutore non l'ha mai indovinato, neanche con 5 indizi, in ${mai.map((l) => NOMI_LINGUE[l]).join(", ")}: leggilo tu`);
  // seconda lettura di Mira: gli indizi che anche riscritti le sembrano falsi
  for (const [l, voci] of Object.entries(e.fattiDubbi || {})) if (lingue.includes(l)) for (const [i, perche] of Object.entries(voci || {})) {
    const testo = "fatto da controllare: " + String(perche).slice(0, 240);
    gialli.push(`${multi ? l.toUpperCase() + " " : ""}indizio ${+i + 1}: ${testo}`);
    ((perIndizio[l] ||= {})[i] ||= []).push(testo);
  }
  if (e.fattiLetti === false) gialli.push("il controllo dei fatti non è riuscito: controllali tu");
  // segnali dai giocatori e dalle partite
  const v = e.voti || {}, su = +v.su || 0, giu = +v.giu || 0;
  if (giu > 0 && giu >= su) gialli.push(`ai giocatori non piace (👍 ${su} · 👎 ${giu})`);
  const st = e.stat || {}, g = +st.g || 0;
  if (g >= 5) {
    const tv = (+st.v || 0) / g;
    if (tv > 0.9) gialli.push(`forse troppo facile: lo trova il ${Math.round(tv * 100)}%`);
    else if (tv < 0.25) gialli.push(`forse troppo difficile: lo trova solo il ${Math.round(tv * 100)}%`);
  }
  if (Array.isArray(e.segnalati) && e.segnalati.length) gialli.push("ha indizi segnalati ancora da sistemare");
  if (Array.isArray(e.daRitradurre) && e.daRitradurre.length) gialli.push(`indizio ${e.daRitradurre.map((i) => i + 1).join(", ")} cambiato in ${NOMI_LINGUE[baseDi(e)]}: le altre lingue vanno rifatte`);
  if (e.origine === "giocatore" || e.proposta === true) gialli.push("proposta di un giocatore: leggila tu");
  const colore = rossi.length ? "rosso" : gialli.length ? "giallo" : "verde";
  const punteggio = Math.round(100 - 40 * rossi.length - 12 * gialli.length + Math.min(20, 2 * su) - Math.min(30, 5 * giu));
  return { colore, motivi: [...rossi, ...gialli], punteggio, perIndizio, lingue, ...(multi ? { mancano: LINGUE.filter((l) => !lingue.includes(l)) } : {}) };
}

const ORDINE = { verde: 0, giallo: 1, rosso: 2 };
/** Ordina per qualità: prima i verdi, poi i gialli, poi i rossi; a parità il punteggio, poi il più recente. */
export function ordinaPerQualita(lista) {
  return lista.sort((a, b) => (ORDINE[a.semaforo.colore] - ORDINE[b.semaforo.colore]) || (b.semaforo.punteggio - a.semaforo.punteggio)
    || String(b.creato || "").localeCompare(String(a.creato || "")));
}
