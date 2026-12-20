// Le app precedenti cercano gli ID solo fra gli enigmi gratuiti installati.
// Non pescare dal Daily, dalle espansioni o dai download di un singolo socio.
import { enigmaDa, inLingua, internazionale, LINGUE_GIOCO, percorsi } from "./percorsi.js";

let condivisi;
function catalogoClub() {
  return condivisi ??= [...new Set([...percorsi.solo, ...percorsi.classica])]
    .map(enigmaDa).filter(e => e && internazionale(e) && LINGUE_GIOCO.every(l => {
      const v = inLingua(e, l);
      return (l === "it" || v !== e) && v.indizi.length === 5 && v.parola && !/\s/.test(v.parola);
    }));
}

// Rotazione giornaliera di Roma, indipendente da chi apre per primo il club.
export function idGiornalieroClub(nome, giorno) {
  const lista = catalogoClub();
  if (!lista.length) return null;
  let inizio = 0;
  for (const ch of nome.toLowerCase()) inizio = (inizio * 31 + ch.codePointAt(0)) >>> 0;
  const n = Math.floor(Date.parse(giorno + "T00:00:00Z") / 86400000);
  return lista[(inizio + n) % lista.length].id;
}

// Tre soluzioni distinte in ogni lingua. Conserva la progressione di difficoltà
// della vecchia selezione, su un campione di 30 parole a rotazione.
export function tappeGuerraClub() {
  const lista = [...catalogoClub()];
  const campione = [];
  const viste = new Set();
  while (lista.length && campione.length < 30) {
    const [e] = lista.splice(Math.floor(Math.random() * lista.length), 1);
    const chiavi = LINGUE_GIOCO.map(l => l + ":" + inLingua(e, l).parola.toLowerCase());
    if (chiavi.some(k => viste.has(k))) continue;
    chiavi.forEach(k => viste.add(k));
    campione.push(e);
  }
  if (campione.length < 3) return [];
  const ordine = { easy: 0, normal: 1, hard: 2 };
  campione.sort((a, b) => (ordine[a.difficolta] ?? 1) - (ordine[b.difficolta] ?? 1));
  return [0, Math.round((campione.length - 1) / 2), campione.length - 1].map(i => campione[i].id);
}

// Una sola scheda su apertura esplicita, mai nelle classifiche o nelle anteprime.
// La chiave italiana serve al client per tema e statistiche.
export function schedaClub(id, lingua) {
  const e = enigmaDa(id);
  if (!e || (!internazionale(e) && e.portata !== lingua)) return null;
  const v = inLingua(e, lingua);
  if ((lingua !== "it" && v === e) || !v.parola || !v.indizi?.length) return null;
  return {
    id, lingua, parola: v.parola, forme: v.forme, indizi: v.indizi, difficolta: e.difficolta,
    spiegazioni: lingua === "it" ? e.spiegazioni : e.lingue[lingua].spiegazioni,
    definizione: lingua === "it" ? e.definizione : e.lingue[lingua].definizione,
    ...(lingua === "it" ? {} : { lingue: { it: { accettate: [e.parola] } } }),
  };
}
