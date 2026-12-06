// Semaforo degli enigmi da approvare (dicembre 2026).
// Stesse regole di strumenti/revisione_enigmi/controlla.py e strumenti/mira/enigmi_v2.py:
//   rosso  = errore sicuro (parola nascosta o sua radice/traduzione, numeri, caratteri di altre lingue,
//            formule o simboli troppo presto, lingue o indizi mancanti)
//   giallo = dubbio da guardare (troppo lungo, senza punto, indizi che si somigliano, nomi propri presto,
//            voti negativi, troppo facile o difficile, proposta di un giocatore, segnalazioni aperte)
//   verde  = ha superato tutti i controlli automatici.
// Non controlla (serve una persona): verità dei fatti, genere grammaticale, scala di rivelazione.
//
// Un enigma può avere le 6 lingue in `lingue`: { it: { accettate: [...], indizi: [5] }, en: {...}, ... }.
// Senza `lingue` si controlla solo l'italiano (parola + forme + indizi).

export const LINGUE = ["it", "en", "es", "pt", "fr", "de"];
const MAX_PAROLE = 18;
const LETTERE = {
  it: "abcdefghijklmnopqrstuvwxyzàèéìíòóùú",
  en: "abcdefghijklmnopqrstuvwxyz",
  es: "abcdefghijklmnopqrstuvwxyzáéíóúüñ",
  pt: "abcdefghijklmnopqrstuvwxyzáâãàçéêíóôõú",
  fr: "abcdefghijklmnopqrstuvwxyzàâæçéèêëîïôœùûüÿ",
  de: "abcdefghijklmnopqrstuvwxyzäöüß",
};
const PUNT = new Set(" .,;:!?'’‘\"“”«»„‚-–—()…¿¡");
const NUMERI = {
  it: "due tre quattro cinque sei sette otto nove dieci cento mille milione milioni miliardi",
  en: "two three four five six seven eight nine ten hundred thousand million millions billion",
  es: "dos tres cuatro cinco seis siete ocho nueve diez cien mil millón millones",
  pt: "dois duas três quatro cinco seis sete oito nove dez cem mil milhão milhões",
  fr: "deux trois quatre cinq six sept huit neuf dix cent mille million millions",
  de: "zwei drei vier fünf sechs sieben acht neun zehn hundert tausend million millionen",
};
const NUMERI_SET = Object.fromEntries(Object.entries(NUMERI).map(([l, s]) => [l, new Set(s.split(" "))]));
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
  return String(s).replace(FORMULA, (g, pos) => (["I", "A", "O", "E", "Y", "U"].includes(g) ? g : /\d/.test(g) || (g.length <= 2 && pos > 0) ? "" : g));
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
  if (l !== "it") return [];
  return [e.parola, ...(Array.isArray(e.forme) ? e.forme : [])].filter(Boolean).map(String);
}
export function indiziDi(e, l) {
  const x = e.lingue && e.lingue[l];
  if (x && Array.isArray(x.indizi)) return x.indizi.map(String);
  return l === "it" ? (Array.isArray(e.indizi) ? e.indizi.map(String) : []) : [];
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
  // Formule e simboli chimici (H2O, CO2, Fe) solo negli indizi 4 e 5 (scelta di Andrei, 6/12/2026). I numeri da soli mai.
  const senza = senzaFormule(s);
  if (senza !== s && i < 3) rosso("formula o simbolo chimico troppo presto (ammessi solo negli indizi 4 e 5)");
  if (/\d/.test(senza) || parole(senza).some((w) => NUMERI_SET[l].has(w.toLowerCase()))) rosso("contiene un numero");
  const lettere = LETTERE[l] || LETTERE.it;
  const strani = [...new Set([...s].filter((c) => !(lettere.includes(c.toLowerCase()) || PUNT.has(c) || /\d/.test(c))))];
  if (strani.length) rosso("caratteri estranei alla lingua: " + strani.join(" "));
  const n = parole(s).length;
  if (n > MAX_PAROLE) giallo(`troppo lungo: ${n} parole (massimo ${MAX_PAROLE})`);
  if (!/[.!?…]\s*$/.test(s)) giallo("manca il punto finale");
  if (/^\s*[\p{L}]+( [\p{L}]+)?\s*:/u.test(s)) giallo("inizia con un'etichetta seguita dai due punti");
  // Nomi di luogo o persona: ammessi solo negli indizi 4 e 5 (svelano troppo presto). In tedesco i nomi hanno sempre la maiuscola.
  if (l !== "de" && i < 3) {
    const maiusc = senza.trim().split(/(?<=[.!?…])\s+/).flatMap((f) => parole(f).slice(1)).filter((w) => /^\p{Lu}/u.test(w));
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
  const lingue = multi ? LINGUE : ["it"];
  const traduzioni = new Set(lingue.flatMap((l) => accettate(e, l)).filter((w) => !/\s/.test(w)).map(norm));
  for (const l of lingue) {
    const ind = indiziDi(e, l), proprie = accettate(e, l), pre = multi ? l.toUpperCase() + " " : "";
    if (!ind.length) { rossi.push(`manca la lingua ${NOMI_LINGUE[l]}`); continue; }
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
  if (Array.isArray(e.daRitradurre) && e.daRitradurre.length) gialli.push(`indizio ${e.daRitradurre.map((i) => i + 1).join(", ")} cambiato in italiano: le altre lingue vanno rifatte`);
  if (e.origine === "giocatore" || e.proposta === true) gialli.push("proposta di un giocatore: leggila tu");
  const colore = rossi.length ? "rosso" : gialli.length ? "giallo" : "verde";
  const punteggio = Math.round(100 - 40 * rossi.length - 12 * gialli.length + Math.min(20, 2 * su) - Math.min(30, 5 * giu));
  return { colore, motivi: [...rossi, ...gialli], punteggio, perIndizio, lingue: multi ? LINGUE.filter((l) => indiziDi(e, l).length) : ["it"] };
}

const ORDINE = { verde: 0, giallo: 1, rosso: 2 };
/** Ordina per qualità: prima i verdi, poi i gialli, poi i rossi; a parità il punteggio, poi il più recente. */
export function ordinaPerQualita(lista) {
  return lista.sort((a, b) => (ORDINE[a.semaforo.colore] - ORDINE[b.semaforo.colore]) || (b.semaforo.punteggio - a.semaforo.punteggio)
    || String(b.creato || "").localeCompare(String(a.creato || "")));
}
