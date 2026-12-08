// Enigmi proposti dai giocatori in qualsiasi delle 6 lingue (dicembre 2026, approvato da Andrei).
// 1. Il giocatore scrive parola e 5 indizi nella sua lingua: controlli automatici subito.
// 2. Poi, in sottofondo, Workers AI scrive la scheda madre italiana (la parola e 5 fatti) e da lì le 6 lingue,
//    con spiegazioni, tipi degli indizi, ritraduzione dei giochi di parole ed etichetta internazionale/locale.
//    Ogni lingua passa gli stessi controlli; una lingua che non li passa si corregge da sola (un tentativo).
// 3. In admin la proposta arriva con il semaforo e le 6 lingue affiancate. Niente llama-server.

export const LINGUE = ["it", "en", "es", "pt", "fr", "de"];
export const NOMI_LINGUE = { it: "italiano", en: "inglese", es: "spagnolo", pt: "portoghese (Brasile)", fr: "francese", de: "tedesco" };
const LETTERE = {
  it: "a-zàèéìíòóùú", en: "a-z", es: "a-záéíóúüñ", pt: "a-záâãàçéêíóôõú", fr: "a-zàâæçéèêëîïôœùûüÿ", de: "a-zäöüß",
};
const NUMERI = {
  it: "due tre quattro cinque sei sette otto nove dieci cento mille milione milioni miliardi",
  en: "two three four five six seven eight nine ten hundred thousand million millions billion",
  es: "dos tres cuatro cinco seis siete ocho nueve diez cien mil millón millones",
  pt: "dois duas três quatro cinco seis sete oito nove dez cem mil milhão milhões",
  fr: "deux trois quatre cinq six sept huit neuf dix cent mille million millions",
  de: "zwei drei vier fünf sechs sieben acht neun zehn hundert tausend million millionen",
};
export { MODELLI_TESTO_APERTI as MODELLI } from "./modelli_aperti.js";
import { MODELLI_TESTO_APERTI as MODELLI, testoRisposta } from "./modelli_aperti.js";

const togliAccenti = (s) => String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
const radice = (w) => { const x = togliAccenti(w).trim(); return x.length <= 5 ? x : x.slice(0, Math.max(5, x.length - 2)); };
const parole = (s) => String(s || "").match(/[\p{L}]+(?:['’-][\p{L}]+)*/gu) || [];

export function parolaValida(parola, lingua = "it") {
  const l = LETTERE[lingua] || LETTERE.it;
  return new RegExp(`^[${l}' -]{2,40}$`, "i").test(parola);
}

// Controlli automatici su una lingua: le stesse regole del catalogo (strumenti/revisione_enigmi/controlla.py
// e strumenti/enigmi_nuovi/controlla_extra.py), nella parte che si può fare senza leggere.
export function controllaLingua(lingua, accettate, indizi, extra = {}) {
  const errori = [], avvisi = [];
  if (!Array.isArray(indizi) || indizi.length !== 5) errori.push("servono 5 indizi");
  const numeri = new Set((NUMERI[lingua] || "").split(" "));
  const radici = (accettate || []).filter(Boolean).map(radice);
  const visti = [];
  (indizi || []).forEach((t, i) => {
    const n = i + 1, ws = parole(t);
    if (!String(t || "").trim()) errori.push(`indizio ${n} vuoto`);
    if (/\d/.test(t)) errori.push(`indizio ${n}: niente cifre`);
    if (ws.some((w) => numeri.has(w.toLowerCase()))) errori.push(`indizio ${n}: niente numeri scritti in lettere`);
    if (ws.length > 18) avvisi.push(`indizio ${n}: ${ws.length} parole (massimo 18)`);
    const tw = " " + ws.map(togliAccenti).join(" ") + " ";
    for (const r of radici) if (r && new RegExp("\\b" + r.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).test(tw)) { errori.push(`indizio ${n}: contiene la parola o la sua radice`); break; }
    const lunghe = new Set(ws.filter((w) => w.length >= 5).map(togliAccenti));
    for (const [j, alt] of visti.entries()) {
      const comuni = [...lunghe].filter((w) => alt.has(w)).length;
      if (lunghe.size && comuni / Math.min(lunghe.size, alt.size || 1) >= 0.7) avvisi.push(`indizi ${j + 1} e ${n} quasi uguali`);
    }
    visti.push(lunghe);
  });
  const tipi = extra.tipi;
  if (Array.isArray(tipi)) tipi.forEach((t, i) => {
    if (t === "gioco" && i !== 2 && i !== 3) errori.push(`indizio ${i + 1}: gioco di parole solo negli indizi 3 e 4`);
    if (t === "gioco" && lingua !== "it" && !String((extra.ritraduzioni || [])[i] || "").trim()) errori.push(`indizio ${i + 1}: gioco di parole senza ritraduzione`);
  });
  if (extra.spiegazioni !== undefined && (!Array.isArray(extra.spiegazioni) || extra.spiegazioni.length !== (indizi || []).length)) avvisi.push("spiegazioni mancanti o incomplete");
  return { errori, avvisi };
}

const ISTRUZIONI = `Sei il redattore degli enigmi di Allusive, un gioco di associazioni di parole. Un enigma è una parola da indovinare e 5 indizi, dal più vago (1) al più preciso (5).
Regole per ogni lingua: massimo 18 parole per indizio, niente cifre né numeri scritti in lettere, niente nomi di persone o marche, mai la parola o la sua radice negli indizi, genere grammaticale che non tradisce la risposta, nomi di luoghi e formule chimiche solo dal terzo indizio. Scala: l'indizio 1 si adatta a 20+ parole, il 2 a 10+, il 3 a 3-5, il 4 a 1-2, il 5 solo alla risposta.
Tipi di indizio: "fatto" (un fatto vero), "immagine" (metafora sulla cosa, si traduce: "ha più denti di quanti ne usi" per pettine), "gioco" (gioco di parole, rima o modo di dire: NON si traduce, ogni lingua ne scrive uno suo che punta alla stessa idea e lo ritraduce in italiano). Un "gioco" solo nell'indizio 3 o 4, al massimo uno per enigma.
Lingue: it, en, es, pt (portoghese del Brasile), fr, de.
Etichetta: "internazionale" se la parola esiste ed è comune in tutte e 6 le lingue e gli indizi reggono in ognuna; altrimenti il codice della sola lingua del giocatore, con il motivo in una riga di italiano semplice.
Rispondi SOLO con JSON valido in questa forma:
{"madre":{"parola":"parola in italiano","fatti":["5 fatti universali in italiano"]},"portata":"internazionale","motivoPortata":"una riga","categoria":"una parola","difficolta":"easy|normal|hard|expert","lingue":{"it":{"accettate":["parola","plurale"],"indizi":["5 indizi"],"tipi":["fatto","fatto","immagine","gioco","fatto"],"ritraduzioni":["","","","",""],"spiegazioni":["5 righe: perché l'indizio porta alla parola, max 20 parole, nella stessa lingua"]},"en":{...},"es":{...},"pt":{...},"fr":{...},"de":{...}}}
Se l'etichetta è locale, in "lingue" metti solo la lingua del giocatore.`;

function leggiJson(testo) {
  if (testo && typeof testo === "object") return testo;
  const t = String(testo || ""), a = t.indexOf("{"), b = t.lastIndexOf("}");
  if (a < 0 || b <= a) return null;
  try { return JSON.parse(t.slice(a, b + 1)); } catch (e) { return null; }
}

async function chiedi(ai, messaggi) {
  let ultimo = null;
  for (const m of MODELLI) {
    try {
      const r = await ai.run(m, { messages: messaggi, max_tokens: 3500, temperature: 0.4 });
      const j = leggiJson(testoRisposta(r));
      if (j) return { j, modello: m };
    } catch (e) { ultimo = e; }
  }
  throw ultimo || new Error("nessuna risposta valida");
}

// Prepara scheda madre, 6 lingue ed etichetta per una proposta. Restituisce i campi da salvare.
export async function preparaSchede(ai, p) {
  const lingua = LINGUE.includes(p.lingua) ? p.lingua : "it";
  const richiesta = `Un giocatore ha proposto questo enigma in ${NOMI_LINGUE[lingua]}.\nParola: ${p.parola}\nIndizi:\n${p.indizi.map((x, i) => `${i + 1}. ${x}`).join("\n")}\n` +
    `Tieni l'idea del giocatore il più possibile; correggi solo ciò che viola le regole. Scrivi la scheda madre e le lingue.`;
  const msg = [{ role: "system", content: ISTRUZIONI }, { role: "user", content: richiesta }];
  const { j, modello } = await chiedi(ai, msg);
  const portata = LINGUE.includes(j.portata) ? j.portata : j.portata === "internazionale" ? "internazionale" : lingua;
  const attese = portata === "internazionale" ? LINGUE : [portata];
  const lingue = {}, semaforo = {};
  for (const lg of attese) {
    let x = j.lingue && j.lingue[lg];
    let c = x ? controllaLingua(lg, x.accettate, x.indizi, x) : { errori: ["lingua mancante"], avvisi: [] };
    if (c.errori.length) {
      // una lingua che non va si corregge da sola, una volta, dicendo cosa non andava
      try {
        const r = await chiedi(ai, [...msg, { role: "assistant", content: JSON.stringify(j).slice(0, 6000) },
          { role: "user", content: `La lingua ${lg} ha questi problemi: ${c.errori.join("; ")}. Riscrivi SOLO quella lingua come JSON {"accettate":[],"indizi":[],"tipi":[],"ritraduzioni":[],"spiegazioni":[]}.` }]);
        const y = r.j.lingue ? r.j.lingue[lg] : r.j;
        const c2 = y ? controllaLingua(lg, y.accettate, y.indizi, y) : c;
        if (y && c2.errori.length < c.errori.length) { x = y; c = c2; }
      } catch (e) { /* resta com'è: l'admin vede il rosso */ }
    }
    if (x) lingue[lg] = { accettate: (x.accettate || []).slice(0, 6).map((s) => String(s).slice(0, 40)), indizi: (x.indizi || []).slice(0, 5).map((s) => String(s).slice(0, 200)),
      tipi: (x.tipi || []).slice(0, 5), ritraduzioni: (x.ritraduzioni || []).slice(0, 5).map((s) => String(s || "").slice(0, 200)), spiegazioni: (x.spiegazioni || []).slice(0, 5).map((s) => String(s).slice(0, 200)) };
    semaforo[lg] = c.errori.length ? "rosso" : c.avvisi.length ? "giallo" : "verde";
    if (c.errori.length || c.avvisi.length) semaforo[lg + "_note"] = [...c.errori, ...c.avvisi].slice(0, 6);
  }
  const colori = attese.map((lg) => semaforo[lg]);
  return {
    madre: j.madre && typeof j.madre === "object" ? { parola: String(j.madre.parola || "").slice(0, 40), fatti: (j.madre.fatti || []).slice(0, 5).map((s) => String(s).slice(0, 200)) } : null,
    portata, motivoPortata: String(j.motivoPortata || "").slice(0, 200),
    categoria: String(j.categoria || "").slice(0, 40), difficolta: ["easy", "normal", "hard", "expert"].includes(j.difficolta) ? j.difficolta : "normal",
    lingue, semaforo: { ...semaforo, tutto: colori.includes("rosso") ? "rosso" : colori.includes("giallo") ? "giallo" : "verde" },
    modello, preparato: new Date().toISOString(),
  };
}

// Spiegazioni di un enigma già approvato (per esempio il Daily di oggi): una riga per indizio, in italiano.
export async function scriviSpiegazioni(ai, v) {
  const testo = `Parola: ${v.parola}\nIndizi:\n${v.indizi.map((x, i) => `${i + 1}. ${x}`).join("\n")}\n` +
    `Per ogni indizio scrivi una riga (max 20 parole, italiano semplice) che spiega perché porta alla parola. Se un indizio è un gioco di parole, di' qual è il gioco. ` +
    `Rispondi SOLO con JSON {"spiegazioni":["...", "...", "...", "...", "..."]}`;
  const { j } = await chiedi(ai, [{ role: "system", content: "Sei il redattore degli enigmi di Allusive." }, { role: "user", content: testo }]);
  const sp = Array.isArray(j.spiegazioni) ? j.spiegazioni.map((x) => String(x || "").trim().slice(0, 200)) : [];
  return sp.length === v.indizi.length && sp.every(Boolean) ? sp : null;
}
