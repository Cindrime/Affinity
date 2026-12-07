// Stile delle scritte (7/12/2026, richiesta di Andrei): dal pannello «Scritta» non si cambiano le
// parole ma lo STILE. Con «tema natalizio» Mira propone 3 stili (colori, bagliore, carattere, effetto)
// per lo stesso testo; il gioco disegna la scritta con quello scelto (widget ScrittaStile).

export const EFFETTI = ["nessuno", "neve", "brillii", "stelle", "cuori", "fiamme", "foglie"];
export const CARATTERI = ["serif", "sans"];
const HEX = /^#[0-9a-fA-F]{6}$/;

/** Controlla uno stile; restituisce lo stile pulito o null. */
export function pulisciStile(s) {
  if (!s || typeof s !== "object") return null;
  const colori = (Array.isArray(s.colori) ? s.colori : []).map(String).filter((c) => HEX.test(c)).slice(0, 3).map((c) => c.toUpperCase());
  if (!colori.length) return null;
  if (colori.length === 1) colori.push(colori[0]);
  const v = {
    nome: String(s.nome || "Stile").replace(/\s+/g, " ").trim().slice(0, 30) || "Stile",
    colori,
    carattere: CARATTERI.includes(s.carattere) ? s.carattere : "serif",
    effetto: EFFETTI.includes(s.effetto) ? s.effetto : "nessuno",
  };
  if (HEX.test(String(s.bagliore || ""))) v.bagliore = String(s.bagliore).toUpperCase();
  return v;
}

/** Stili pronti, se l'IA non risponde: si sceglie il gruppo dalle parole della richiesta. */
const PRONTI = [
  [/natal|xmas|christmas|invern|neve/i, [
    { nome: "Neve d'argento", colori: ["#FFFFFF", "#CFE8FF", "#9CC9F5"], bagliore: "#BFE3FF", carattere: "serif", effetto: "neve" },
    { nome: "Rosso Natale", colori: ["#FFB3B3", "#FF5A6A", "#E0243B"], bagliore: "#FFD27A", carattere: "serif", effetto: "neve" },
    { nome: "Oro e abete", colori: ["#FFE9A6", "#E9C88D", "#3FA34D"], bagliore: "#FFE08A", carattere: "serif", effetto: "brillii" },
  ]],
  [/hallow|zucc|spett|paur/i, [
    { nome: "Zucca", colori: ["#FFB347", "#FF7A00"], bagliore: "#FF9F1C", carattere: "serif", effetto: "fiamme" },
    { nome: "Notte stregata", colori: ["#C77DFF", "#7B2CBF"], bagliore: "#9D4EDD", carattere: "serif", effetto: "stelle" },
    { nome: "Verde pozione", colori: ["#B9FF66", "#4CAF50"], bagliore: "#B9FF66", carattere: "sans", effetto: "brillii" },
  ]],
  [/amor|valent|cuor|san valentino/i, [
    { nome: "Rosa tenero", colori: ["#FFD1E8", "#FF8FC7"], bagliore: "#FF8FC7", carattere: "serif", effetto: "cuori" },
    { nome: "Rosso passione", colori: ["#FF6B8A", "#C9184A"], bagliore: "#FF4D6D", carattere: "serif", effetto: "cuori" },
    { nome: "Oro rosa", colori: ["#FFE5D9", "#F4A6A6", "#E9C88D"], bagliore: "#FFD6E0", carattere: "serif", effetto: "brillii" },
  ]],
];
const BASE = [
  { nome: "Oro cosmico", colori: ["#FFF1C7", "#E9C88D", "#B8894A"], bagliore: "#FFE08A", carattere: "serif", effetto: "brillii" },
  { nome: "Nebulosa", colori: ["#E6D5FF", "#A78BFA", "#7C3AED"], bagliore: "#C4B5FD", carattere: "serif", effetto: "stelle" },
  { nome: "Ghiaccio", colori: ["#FFFFFF", "#A5F3FC"], bagliore: "#67E8F9", carattere: "sans", effetto: "nessuno" },
];
export function stiliPronti(richiesta) {
  for (const [re, l] of PRONTI) if (re.test(richiesta)) return l.map(pulisciStile);
  return BASE.map(pulisciStile);
}

/** Tre stili per una scritta: dall'IA (Workers AI), altrimenti quelli pronti. */
export async function proposteStile(chiediAI, { testo, richiesta, dove }) {
  const t = await chiediAI(
    "Sei il grafico di Allusive, un gioco di parole per iPhone dallo stile cosmico ed elegante (sfondo blu notte e viola). " +
    "Devi proporre 3 STILI GRAFICI per una scritta del gioco. Le parole NON cambiano: la scritta resta «" + testo + "».\n" +
    "Dove appare: " + (dove || "nella Home") + "\nCosa vuole l'admin: " + richiesta + "\n" +
    "Ogni stile ha: nome (2-3 parole in italiano), colori (2 o 3 colori esadecimali #RRGGBB per una sfumatura dall'alto in basso, chiari e luminosi, ben leggibili sul blu notte: niente colori scuri), " +
    "bagliore (un colore #RRGGBB), carattere («serif» elegante o «sans» moderno), effetto (uno tra: " + EFFETTI.join(", ") + ").\n" +
    'Rispondi solo con JSON {"stili": [{"nome": "...", "colori": ["#...", "#..."], "bagliore": "#...", "carattere": "serif", "effetto": "neve"}, ...]} con 3 stili diversi.', 500);
  let lista = [];
  try {
    const a = t.indexOf("{"), z = t.lastIndexOf("}");
    lista = JSON.parse(t.slice(a, z + 1)).stili;
  } catch (e) { lista = []; }
  const stili = (Array.isArray(lista) ? lista : []).map(pulisciStile).filter(Boolean).slice(0, 3);
  for (const s of stiliPronti(richiesta)) if (stili.length < 3 && !stili.some((x) => x.nome === s.nome)) stili.push(s);
  return stili;
}
