// Una pennellata per messaggio, al sollevamento del dito. Colore seguito da
// coppie x,y a 8 bit in esadecimale. Il limite
// complessivo è più stretto per contenere lo stato spedito a ogni telefono.
import { estraiTesto } from "./party_varieta.js";
import { protagonista } from "./party_attivita.js";

const MAX_INCHIOSTRO = 12000;
import { piana } from "./composti.js";

const normalizza = (p) => p.trim().toLowerCase().normalize("NFC").replace(/[’`]/g, "'").replace(/\s+/g, " ");

export const disegno = {
  minGiocatori: 2,
  inizia(s, d, { ora, rnd }) {
    const presenti = s.giocatori.filter(g => !g.uscito && g.online !== false);
    if (!presenti.length || !d.spunti?.length) throw Error("Disegno non disponibile.");
    const artista = protagonista(s, presenti, rnd);
    s.round.dati = {
      artista: artista.id, nome: artista.nome, parola: estraiTesto(s, d.spunti, rnd),
      tratti: [], revisione: 0, inchiostro: MAX_INCHIOSTRO, indovinato: [], prove: {},
    };
    s.fase = "gioco";
    s.scadenza = ora + Math.min(180, Math.max(20, Number(d.secondi) || 70)) * 1000;
  },

  azione(s, d, g, a, { ora }) {
    if (s.fase !== "gioco" || ora >= s.scadenza) return { errore: "Il round è chiuso." };
    const r = s.round.dati;
    if (g.id === r.artista) {
      // La scadenza identifica anche la partita dopo una rivincita.
      const prefisso = s.scadenza + "/" + r.revisione + "/";
      if (typeof a.scelta !== "string" || !a.scelta.startsWith(prefisso)) return { errore: "Ricarica il foglio e riprova." };
      const tratto = a.scelta.slice(prefisso.length);
      if (tratto === "-" && r.tratti.length) {
        r.inchiostro += r.tratti.pop().length;
      } else {
        if (tratto.length > 673 || !/^[012](?:[a-f0-9]{4})+$/.test(tratto)) return { errore: "Tratto non valido." };
        if (tratto.length > r.inchiostro || r.tratti.length >= 128) return { errore: "Foglio pieno. Annulla un tratto." };
        r.tratti.push(tratto);
        r.inchiostro -= tratto.length;
      }
      r.revisione++;
      return { ok: true };
    }
    if (r.indovinato.includes(g.id)) return { errore: "Hai già indovinato!" };
    if (typeof a.testo !== "string" || !a.testo.trim() || a.testo.length > 60) return { errore: "Scrivi una parola." };
    const prove = r.prove[g.id] ||= [];
    if (prove.length >= 60) return { errore: "Hai finito i tentativi." };
    const parola = normalizza(a.testo);
    if (prove.includes(parola)) return { errore: "L’hai già provata." };
    prove.push(parola);
    const esatta = parola === normalizza(r.parola) || (/[\s'-]/.test(r.parola + parola) && piana(parola) === piana(r.parola));
    if (esatta) r.indovinato.push(g.id);
    return { ok: true, esatta, fatto: esatta && s.giocatori.every(x =>
      x.uscito || x.online === false || x.id === r.artista || r.indovinato.includes(x.id)
    ) };
  },

  fineFase(s) {
    const r = s.round.dati;
    for (const id of r.indovinato) s.round.punti[id] = 100;
    if (r.indovinato.length) s.round.punti[r.artista] = 100;
    return true;
  },

  vista(s, chi) {
    const r = s.round.dati;
    const artista = chi?.id === r.artista;
    return {
      artista: r.artista, nome: r.nome, tratti: r.tratti, indovinato: r.indovinato,
      ...(artista || s.fase === "svela" ? { parola: r.parola } : {}),
      ...(artista ? { revisione: r.revisione, inchiostro: r.inchiostro } : {}),
      ...(chi && !artista ? { provate: (r.prove[chi.id] || []).slice(-3).reverse() } : {}),
    };
  },
};
