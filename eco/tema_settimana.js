// Tema della settimana per il Daily (dicembre 2026, idea approvata da Andrei).
// Ogni settimana ha un filo: nelle occasioni segue il calendario dei temi stagionali della home
// (Natale, Carnevale, Halloween...), le altre settimane gira su un elenco fisso.
// Il Daily sceglie prima gli enigmi del tema; se non ce ne sono, va avanti come sempre.

import { romaGiorno, temaDailyOccasione } from "./temi_feste.js";
import nomiTemi from "./temi_settimanali_lingue.json" with { type: "json" };

export const TEMI = {
  spazio: { nome: nomiTemi.it.spazio, emoji: "🚀", parole: ["spazio", "astronom", "pianet", "stell", "galass", "cosmo", "universo", "orbita", "luna", "sole"] },
  cucina: { nome: nomiTemi.it.cucina, emoji: "🍳", parole: ["cucin", "cibo", "aliment", "piatt", "frutta", "verdur", "dolc", "bevand", "spezi", "ricett"] },
  mare: { nome: nomiTemi.it.mare, emoji: "🌊", parole: ["mare", "ocean", "acqua", "pesc", "spiaggi", "nav", "isol", "marin"] },
  natura: { nome: nomiTemi.it.natura, emoji: "🌿", parole: ["natura", "pianta", "fior", "albero", "bosco", "forest", "montagn", "fium", "paesagg", "geograf"] },
  animali: { nome: nomiTemi.it.animali, emoji: "🦉", parole: ["animal", "mammifer", "uccell", "insett", "rettil", "pesc"] },
  musica: { nome: nomiTemi.it.musica, emoji: "🎻", parole: ["musica", "strument", "suono", "canzon", "orchestr"] },
  arte: { nome: nomiTemi.it.arte, emoji: "🎭", parole: ["arte", "pittur", "scultur", "teatro", "cinema", "letteratur", "maschera"] },
  mestieri: { nome: nomiTemi.it.mestieri, emoji: "🧰", parole: ["mestier", "lavor", "professio", "attrezz", "utensil"] },
  scienza: { nome: nomiTemi.it.scienza, emoji: "🔬", parole: ["scienz", "fisic", "chimic", "biolog", "element", "laborator", "tecnolog"] },
  emozioni: { nome: nomiTemi.it.emozioni, emoji: "💗", parole: ["emozion", "sentiment", "stato d'animo", "psicolog", "amore"] },
  viaggio: { nome: nomiTemi.it.viaggio, emoji: "🧭", parole: ["viagg", "trasport", "citt", "luogh", "paes", "geograf"] },
  corpo: { nome: nomiTemi.it.corpo, emoji: "🫀", parole: ["corpo", "salute", "medicin", "anatomi", "sport"] },
  sport: { nome: nomiTemi.it.sport, emoji: "🏅", parole: ["sport", "gioc", "gara", "atlet"] },
  inverno: { nome: nomiTemi.it.inverno, emoji: "❄️", parole: ["inverno", "neve", "ghiacc", "freddo", "montagn"] },
  natale: { nome: nomiTemi.it.natale, emoji: "🎄", parole: ["natale", "inverno", "neve", "fest", "regal", "dolc"] },
  miti: { nome: nomiTemi.it.miti, emoji: "🐉", parole: ["mit", "leggend", "fiab", "mostr", "magia", "storia"] },
};

export function nomeTemaSettimana(tema, lingua) {
  const nomi = lingua !== "it" && Object.hasOwn(nomiTemi, lingua) ? nomiTemi[lingua] : null;
  return nomi?.[tema.id] ?? tema.nome;
}

// Le occasioni (Natale, San Valentino, Carnevale, Halloween...) vengono dallo stesso calendario dei
// temi delle feste della Home (eco/temi_feste.js), più inverno ed estate che toccano solo il Daily.
const GIRO = ["spazio", "cucina", "natura", "musica", "animali", "scienza", "arte", "viaggio", "mestieri", "corpo", "sport", "emozioni"];


// lunedì (ora di Roma) della settimana del giorno dato: il tema cambia il lunedì
function lunedi(giorno) {
  const x = new Date(giorno + "T12:00:00Z"), g = x.getUTCDay() || 7;
  x.setUTCDate(x.getUTCDate() - (g - 1));
  return x;
}

export function temaSettimana(d = new Date()) {
  const giorno = romaGiorno(d), occasione = temaDailyOccasione(giorno);
  if (occasione && TEMI[occasione]) return { id: occasione, ...TEMI[occasione], dal: romaGiorno(lunedi(giorno)) };
  const l = lunedi(giorno), n = Math.floor(l.getTime() / (7 * 86400000));
  const id = GIRO[((n % GIRO.length) + GIRO.length) % GIRO.length];
  return { id, ...TEMI[id], dal: romaGiorno(l) };
}

// L'enigma va bene per il tema? Guarda i temi scritti nell'enigma, poi tema, categoria e sottocategoria.
export function adattoAlTema(v, tema) {
  if (!v || !tema) return false;
  if (Array.isArray(v.temi) && v.temi.includes(tema.id)) return true;
  const testo = [v.tema, v.categoria, v.sottocategoria].filter((x) => typeof x === "string").join(" ").toLowerCase();
  return !!testo && (TEMI[tema.id]?.parole || []).some((p) => testo.includes(p));
}
