// Tema della settimana per il Daily (dicembre 2026, idea approvata da Andrei).
// Ogni settimana ha un filo: nelle occasioni segue il calendario dei temi stagionali della home
// (Natale, Carnevale, Halloween...), le altre settimane gira su un elenco fisso.
// Il Daily sceglie prima gli enigmi del tema; se non ce ne sono, va avanti come sempre.

import { romaGiorno, temaDailyOccasione } from "./temi_feste.js";

export const TEMI = {
  spazio: { nome: "Settimana dello spazio", emoji: "🚀", parole: ["spazio", "astronom", "pianet", "stell", "galass", "cosmo", "universo", "orbita", "luna", "sole"] },
  cucina: { nome: "Settimana della cucina", emoji: "🍳", parole: ["cucin", "cibo", "aliment", "piatt", "frutta", "verdur", "dolc", "bevand", "spezi", "ricett"] },
  mare: { nome: "Settimana del mare", emoji: "🌊", parole: ["mare", "ocean", "acqua", "pesc", "spiaggi", "nav", "isol", "marin"] },
  natura: { nome: "Settimana della natura", emoji: "🌿", parole: ["natura", "pianta", "fior", "albero", "bosco", "forest", "montagn", "fium", "paesagg", "geograf"] },
  animali: { nome: "Settimana degli animali", emoji: "🦉", parole: ["animal", "mammifer", "uccell", "insett", "rettil", "pesc"] },
  musica: { nome: "Settimana della musica", emoji: "🎻", parole: ["musica", "strument", "suono", "canzon", "orchestr"] },
  arte: { nome: "Settimana dell'arte", emoji: "🎭", parole: ["arte", "pittur", "scultur", "teatro", "cinema", "letteratur", "maschera"] },
  mestieri: { nome: "Settimana dei mestieri", emoji: "🧰", parole: ["mestier", "lavor", "professio", "attrezz", "utensil"] },
  scienza: { nome: "Settimana della scienza", emoji: "🔬", parole: ["scienz", "fisic", "chimic", "biolog", "element", "laborator", "tecnolog"] },
  emozioni: { nome: "Settimana delle emozioni", emoji: "💗", parole: ["emozion", "sentiment", "stato d'animo", "psicolog", "amore"] },
  viaggio: { nome: "Settimana del viaggio", emoji: "🧭", parole: ["viagg", "trasport", "citt", "luogh", "paes", "geograf"] },
  corpo: { nome: "Settimana del corpo", emoji: "🫀", parole: ["corpo", "salute", "medicin", "anatomi", "sport"] },
  sport: { nome: "Settimana dello sport", emoji: "🏅", parole: ["sport", "gioc", "gara", "atlet"] },
  inverno: { nome: "Settimana dell'inverno", emoji: "❄️", parole: ["inverno", "neve", "ghiacc", "freddo", "montagn"] },
  natale: { nome: "Settimana di Natale", emoji: "🎄", parole: ["natale", "inverno", "neve", "fest", "regal", "dolc"] },
  miti: { nome: "Settimana dei miti", emoji: "🐉", parole: ["mit", "leggend", "fiab", "mostr", "magia", "storia"] },
};

const NOMI_TRADOTTI = {
  spazio: { en: "Space Week", es: "Semana del espacio", fr: "Semaine de l’espace", de: "Weltraumwoche", pt: "Semana do espaço" },
  cucina: { en: "Cooking Week", es: "Semana de la cocina", fr: "Semaine de la cuisine", de: "Kochwoche", pt: "Semana da culinária" },
  mare: { en: "Sea Week", es: "Semana del mar", fr: "Semaine de la mer", de: "Meereswoche", pt: "Semana do mar" },
  natura: { en: "Nature Week", es: "Semana de la naturaleza", fr: "Semaine de la nature", de: "Naturwoche", pt: "Semana da natureza" },
  animali: { en: "Animal Week", es: "Semana de los animales", fr: "Semaine des animaux", de: "Tierwoche", pt: "Semana dos animais" },
  musica: { en: "Music Week", es: "Semana de la música", fr: "Semaine de la musique", de: "Musikwoche", pt: "Semana da música" },
  arte: { en: "Art Week", es: "Semana del arte", fr: "Semaine de l’art", de: "Kunstwoche", pt: "Semana da arte" },
  mestieri: { en: "Jobs Week", es: "Semana de los oficios", fr: "Semaine des métiers", de: "Woche der Berufe", pt: "Semana das profissões" },
  scienza: { en: "Science Week", es: "Semana de la ciencia", fr: "Semaine de la science", de: "Wissenschaftswoche", pt: "Semana da ciência" },
  emozioni: { en: "Emotions Week", es: "Semana de las emociones", fr: "Semaine des émotions", de: "Woche der Gefühle", pt: "Semana das emoções" },
  viaggio: { en: "Travel Week", es: "Semana de los viajes", fr: "Semaine des voyages", de: "Woche des Reisens", pt: "Semana das viagens" },
  corpo: { en: "Human Body Week", es: "Semana del cuerpo humano", fr: "Semaine du corps humain", de: "Woche des menschlichen Körpers", pt: "Semana do corpo humano" },
  sport: { en: "Sports Week", es: "Semana del deporte", fr: "Semaine du sport", de: "Sportwoche", pt: "Semana do esporte" },
  inverno: { en: "Winter Week", es: "Semana del invierno", fr: "Semaine de l’hiver", de: "Winterwoche", pt: "Semana do inverno" },
  natale: { en: "Christmas Week", es: "Semana de Navidad", fr: "Semaine de Noël", de: "Weihnachtswoche", pt: "Semana de Natal" },
  miti: { en: "Mythology Week", es: "Semana de los mitos", fr: "Semaine des mythes", de: "Woche der Mythen", pt: "Semana dos mitos" },
};

export function nomeTemaSettimana(tema, lingua) {
  return NOMI_TRADOTTI[tema.id]?.[lingua] ?? tema.nome;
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
