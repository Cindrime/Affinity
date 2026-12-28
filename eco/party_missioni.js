// Le missioni non assegnano punti sulla parola del giocatore.
// Solo il voto finale sul Traditore può cambiare la classifica.
import { ruoloSegreto } from "./party_varieta.js";
const presenti = s => s.giocatori.filter(g => !g.uscito);

export function assegna(s, mazzo, rnd, conTraditore) {
  const gruppo = presenti(s);
  s.missioni = {};
  s.traditore = conTraditore && gruppo.filter(g => !s.varietaAttiva || g.online !== false).length >= 3 ? ruoloSegreto(s, gruppo, "traditore", rnd)?.id ?? null : null;
  if (s.varietaAttiva) {
    // Carte uniche: uno scambio non ripropone al vicino la propria ultima carta.
    for (const [i,g] of gruppo.entries()) {
      if (g.id === s.traditore || mazzo[i] !== g.ultimaMissione) continue;
      const j = mazzo.findIndex((x,k) => k !== i && x !== g.ultimaMissione &&
        gruppo[k]?.ultimaMissione !== mazzo[i]);
      if (j >= 0) [mazzo[i],mazzo[j]] = [mazzo[j],mazzo[i]];
    }
  }
  gruppo.forEach((g, i) => {
    if (s.varietaAttiva && g.id !== s.traditore) g.ultimaMissione = mazzo[i];
    s.missioni[g.id] = {
      testo: g.id === s.traditore ? "Convinci qualcuno a cambiare idea su una risposta senza farti scoprire." : mazzo[i],
      fatta: false,
    };
  });
}

export function segna(s, id, fatta) {
  const carta = s.missioni?.[id];
  if (!carta || typeof fatta !== "boolean" || !presenti(s).some(g => g.id === id) ||
      s.fase === "attesa" || s.fase === "fine") return { errore: "Missione non disponibile." };
  carta.fatta = fatta;
  return { ok: true };
}

export function mostraCarte(s, chi, out) {
  if (!s.missioni || s.fase === "attesa") return;
  if (s.fase === "fine") {
    out.missioni = presenti(s).map(g => ({ nome: g.nome, ...s.missioni[g.id], traditore: g.id === s.traditore }));
  } else if (chi && !chi.uscito && s.missioni[chi.id]) {
    out.io.missione = { ...s.missioni[chi.id], traditore: chi.id === s.traditore };
  }
}

export const traditore = {
  minGiocatori: 3,
  inizia(s, d, { ora }) {
    if (!presenti(s).some(g => g.id === s.traditore)) throw Error("Traditore assente");
    s.round.dati = { voti: {} };
    s.fase = "vota";
    s.scadenza = ora + (d.secondi || 30) * 1000;
  },
  azione(s, d, g, { voto }) {
    if (s.fase !== "vota" || g.id === voto || !presenti(s).some(x => x.id === voto)) return { errore: "Scegli un altro giocatore." };
    s.round.dati.voti[g.id] = voto;
    return { ok: true };
  },
  tuttiPronti: s => presenti(s).filter(g => g.online !== false).every(g => s.round.dati.voti[g.id]),
  fineFase(s) {
    const gruppo = presenti(s);
    const voti = s.round.dati.voti;
    const validi = gruppo.filter(g => gruppo.some(x => x.id === voti[g.id]));
    const conta = {};
    for (const g of validi) {
      const id = voti[g.id];
      conta[id] = (conta[id] || 0) + 1;
      if (id === s.traditore) s.round.punti[g.id] = 50;
    }
    const presi = conta[s.traditore] || 0;
    const scoperto = presi > 0 && gruppo.every(g => g.id === s.traditore || (conta[g.id] || 0) < presi);
    if (!scoperto && validi.length >= 2 && gruppo.some(g => g.id === s.traditore && voti[g.id])) {
      s.round.punti[s.traditore] = 100;
    }
    Object.assign(s.round.dati, { conta, scoperto });
    return true;
  },
  vista(s, chi) {
    const { voti, conta, scoperto } = s.round.dati;
    return conta ? { conta, scoperto, traditore: s.traditore } :
      { numero: Object.keys(voti).length, mioVoto: chi ? voti[chi.id] : undefined };
  }
};
