// Casi del Detective in più lingue (8/12/2026).
// Un caso è UNO solo (stesso id «caso-N», stessa copertina, stesso «già letto» sul telefono):
// la versione italiana è il caso salvato (gc:), le altre lingue sono traduzioni dello stesso caso.
// Le traduzioni arrivano da due posti:
//  - il file contenuti/casi-lingue.json (traduzioni fatte da Andrei, legate al titolo italiano «originale»);
//  - il campo «lingue» del caso salvato (rotta /api/casi-lingua col token, per le traduzioni future dal pod).
// Ripiego (decisione di Andrei 8/12): lingua del giocatore, poi inglese. Un caso solo in italiano
// resta solo per chi gioca in italiano (nelle altre lingue l'app mostra l'avviso «solo in italiano»).

export const LINGUE_CASI = ["it", "en", "es", "pt", "fr", "de"];
const RIPIEGO = { it: ["it"], en: ["en"], es: ["es", "en"], pt: ["pt", "en"], fr: ["fr", "en"], de: ["de", "en"] };

export const titoloChiave = (t) => String(t || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/[^a-z0-9]+/g, " ").trim();

export function linguaCaso(l) {
  const x = String(l || "").toLowerCase().slice(0, 2);
  return LINGUE_CASI.includes(x) ? x : null;
}

// Una traduzione vale solo se racconta LO STESSO caso: stessi sospettati (nomi), stesso colpevole,
// stesso numero di capitoli e, in ogni capitolo, la parola nascosta al posto di un solo «___».
// Restituisce il motivo del rifiuto, o null se va bene.
export function motivoTraduzioneNonValida(base, tr) {
  if (!tr) return "caso tradotto non valido";
  const nomi = (c) => (c.sospettati || []).map((s) => String(s.nome || "").trim().toLowerCase()).sort().join("|");
  if (nomi(base) !== nomi(tr)) return "sospettati diversi dall'originale";
  if (String(base.colpevole || "").trim().toLowerCase() !== String(tr.colpevole || "").trim().toLowerCase()) return "colpevole diverso dall'originale";
  if ((base.capitoli || []).length !== (tr.capitoli || []).length) return "numero di capitoli diverso";
  // misteri: stesse spiegazioni, e quella vera nello stesso posto
  const vere = (c) => (c.spiegazioni || []).map((s) => (s.vera ? 1 : 0)).join("");
  if (vere(base) !== vere(tr)) return "spiegazioni diverse dall'originale";
  for (const [i, c] of tr.capitoli.entries()) {
    if (c.parola && (String(c.testo).match(/___/g) || []).length !== 1) return "capitolo " + (i + 1) + ": serve un solo ___";
    if (!c.parola && String(c.testo).includes("___")) return "capitolo " + (i + 1) + ": ___ senza parola";
  }
  return null;
}

// Solo il testo della versione tradotta: id, tema, stato e date restano quelli del caso.
const CAMPI_TESTO = ["tipo", "titolo", "intro", "sospettati", "colpevole", "movente", "moventiFalsi", "capitoli", "finale", "saga", "domanda", "spiegazioni", "epilogo"];
export const soloTesto = (c) => Object.fromEntries(CAMPI_TESTO.filter((k) => c[k] !== undefined).map((k) => [k, c[k]]));

// Tutte le versioni di un caso: { it: caso, en: {...}, ... } (le traduzioni sbagliate sono già scartate).
export function versioniCaso(caso, extra, pulisci) {
  const v = { it: soloTesto(caso) };
  const aggiungi = (l, x) => {
    const lg = linguaCaso(l); if (!lg || lg === "it" || !x) return;
    const c = pulisci({ ...x, tema: caso.tema, ...(caso.tipo ? { tipo: caso.tipo } : {}) });
    if (!c || motivoTraduzioneNonValida(caso, c)) return;
    v[lg] = soloTesto(c);
  };
  // il file è la base; quanto salvato nel caso (rotte /api/casi-lingua e /api/casi-testo) lo sostituisce: è più recente
  const chiave = titoloChiave(caso.titolo);
  for (const x of extra || []) {
    if (!x || typeof x !== "object") continue;
    if ((x.id && x.id === caso.id) || (!x.id && titoloChiave(x.originale) === chiave)) aggiungi(x.lingua, x);
  }
  for (const [l, x] of Object.entries(caso.lingue || {})) aggiungi(l, x);
  return v;
}

// L'elenco per i giocatori.
// - con «lingua» (build future): un libro per caso, nella lingua del giocatore o col ripiego;
// - senza (build già uscite, che tengono nella vetrina solo i casi con «lingua» uguale a quella dell'app):
//   ogni caso compare una volta per ogni lingua che può leggerlo, con lo stesso id.
export function casiPerLingua(casi, extra, pulisci, lingua) {
  const out = [];
  const richieste = lingua ? [lingua] : LINGUE_CASI;
  for (const caso of casi) {
    const { lingue, ...base } = caso;
    const v = versioniCaso(caso, extra, pulisci);
    for (const l of richieste) {
      const da = (RIPIEGO[l] || ["it"]).find((x) => v[x]);
      if (!da) continue;
      out.push({ ...base, ...v[da], lingua: l, ...(da !== l ? { linguaTesto: da } : {}) });
    }
  }
  return out;
}
