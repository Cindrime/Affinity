// Tema della settimana per il Daily (dicembre 2026, idea approvata da Andrei).
// Ogni settimana ha un filo: nelle occasioni segue il calendario dei temi stagionali della home
// (Natale, Carnevale, Halloween...), le altre settimane gira su un elenco fisso.
// Il Daily sceglie prima gli enigmi del tema; se non ce ne sono, va avanti come sempre.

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

// Occasioni: [mese-giorno inizio, mese-giorno fine, tema]. Stesse date del calendario dei temi stagionali.
const OCCASIONI = [
  ["12-08", "12-31", "natale"],
  ["01-01", "01-06", "natale"],
  ["01-07", "01-31", "inverno"],
  ["02-10", "02-16", "emozioni"], // San Valentino
  ["06-20", "08-31", "mare"], // estate e Ferragosto
  ["10-25", "11-02", "miti"], // Halloween
];
const GIRO = ["spazio", "cucina", "natura", "musica", "animali", "scienza", "arte", "viaggio", "mestieri", "corpo", "sport", "emozioni"];

const romaGiorno = (d) => d.toLocaleDateString("sv-SE", { timeZone: "Europe/Rome" }); // AAAA-MM-GG

// lunedì (ora di Roma) della settimana del giorno dato: il tema cambia il lunedì
function lunedi(giorno) {
  const x = new Date(giorno + "T12:00:00Z"), g = x.getUTCDay() || 7;
  x.setUTCDate(x.getUTCDate() - (g - 1));
  return x;
}

export function temaSettimana(d = new Date()) {
  const giorno = romaGiorno(d), md = giorno.slice(5);
  for (const [da, a, id] of OCCASIONI) if (md >= da && md <= a) return { id, ...TEMI[id], dal: romaGiorno(lunedi(giorno)) };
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
