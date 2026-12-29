// Attività in salotto. Lo stato persistito contiene solo dati serializzabili.
// Nessuna risposta privata viene copiata in blocco nella vista della sala.
import { estraiTesto } from "./party_varieta.js";
const presenti = s => s.giocatori.filter(g => !g.uscito);
const attivi = s => presenti(s).filter(g => g.online !== false);
const pubblico = s => presenti(s).filter(g => g.id !== s.round.dati.protagonista);
const estrai = (lista, rnd) => lista[Math.floor(rnd() * lista.length)];
const chiuso = { errore: "Non è il tuo turno." };
const svelato = s => ["svela", "classifica", "fine"].includes(s.fase);
const pronto = (s, campo, tutti = false) => attivi(s).every(g =>
  (!tutti && g.id === s.round.dati.protagonista) || s.round.dati[campo][g.id] != null);

function fase(s, nome, ora, secondi) {
  s.fase = nome;
  s.scadenza = ora + Math.min(300, Math.max(5, Number(secondi) || 30)) * 1000;
}

// Disegno, mimo, processo e le altre scene condividono la rotazione.
// Il conteggio sul giocatore attraversa le rivincite, stat.scene riguarda
// soltanto la serata corrente (per le premiazioni).
export function protagonista(s, gruppo, rnd) {
  const turni = g => g.turniScena ?? g.stat.scene ?? 0;
  const minimo = Math.min(...gruppo.map(turni));
  const candidati = gruppo.filter(g => turni(g) === minimo);
  const attore = estrai(candidati.length > 1
    ? candidati.filter(g => g.id !== s.ultimoAttore)
    : candidati, rnd);
  s.ultimoAttore = attore.id;
  attore.turniScena = minimo + 1;
  attore.stat.scene = (attore.stat.scene || 0) + 1;
  return attore;
}

function inizia(s, d, { ora, rnd }) {
  const gruppo = attivi(s);
  if (!d.spunti?.length || !gruppo.length) throw Error("Mancano spunti o giocatori.");
  const r = s.round.dati = { risposte: {}, voti: {}, scelte: {}, trovate: {} };
  if (d.tipo === "storia") {
    const inizio = Math.floor(rnd() * gruppo.length);
    r.ordine = [...gruppo.slice(inizio), ...gruppo.slice(0, inizio)].map(g => g.id);
    r.turno = 0;
    r.protagonista = r.ordine[0];
  } else if (d.tipo !== "chi_di_noi") {
    r.protagonista = protagonista(s, gruppo, rnd).id;
  }
  const nome = gruppo.find(g => g.id === r.protagonista)?.nome;
  r.spunto = estraiTesto(s, d.spunti, rnd).replaceAll("{nome}", () => nome || "");
  fase(s, "gioco", ora, d.secondi);
}

function vista(s, chi) {
  const r = s.round.dati;
  const out = { protagonista: r.protagonista, fatti: 0 };
  if (s.round.tipo !== "mimo" || svelato(s) || chi?.id === r.protagonista) out.spunto = r.spunto;
  if (chi) {
    out.mia = r.risposte[chi.id] ?? null;
    out.scelta = r.scelte[chi.id] ?? null;
    out.mioVoto = r.voti[chi.id] ?? null;
    out.trovata = !!r.trovate[chi.id];
  }
  return out;
}

function giuria(opzioni) {
  return {
    minGiocatori: 2,
    inizia,
    azione(s, d, g, a) {
      if (s.fase !== (d.tipo === "processo" ? "vota" : "gioco") || s.round.dati.protagonista === g.id) return chiuso;
      if (![0, 1].includes(a.scelta)) return { errore: "Scegli una delle due opzioni." };
      s.round.dati.scelte[g.id] = a.scelta;
      return { ok: true, fatto: pronto(s, "scelte") };
    },
    fineFase(s) {
      const r = s.round.dati;
      r.conteggi = [0, 0];
      for (const { id } of pubblico(s)) {
        const scelta = r.scelte[id];
        if (scelta == null) continue;
        r.conteggi[scelta]++;
        s.round.punti[id] = 25;
      }
      const [si, no] = r.conteggi;
      if (s.round.tipo === "non_ridere" && si) {
        const g = presenti(s).find(x => x.id === r.protagonista);
        if (g) g.stat.risate = (g.stat.risate || 0) + si;
      }
      s.round.punti[r.protagonista] = si ? Math.round(100 * si / (si + no)) : 0;
      return true;
    },
    vista(s, chi) {
      const r = s.round.dati;
      const out = { ...vista(s, chi), opzioni, fatti: Object.keys(r.scelte).length };
      if (s.fase !== "gioco") out.difesa = r.risposte[r.protagonista] || "";
      if (svelato(s)) out.conteggi = r.conteggi;
      return out;
    },
  };
}

export function creaAttivita({ normalizza, pulisci }) {
  const testo = a => typeof a.testo === "string" ? pulisci(a.testo, 60) : "";
  // Confronto letterale per i giochi dal vivo, senza consultare il motore delle affinità.
  const chiave = x => normalizza(x).normalize("NFD").replace(/\p{M}/gu, "")
    .replace(/^(?:(?:il|lo|la|gli|le|i|un|una|uno)\s+|(?:l|un)')/u, "").replace(/[.!?]+$/, "").replace(/[\s'-]/g, "");
  const tribunale = giuria(["Innocente", "Colpevole"]);

  function indovinello(mimo) {
    return {
      minGiocatori: 2,
      inizia,
      azione(s, d, g, a) {
        const r = s.round.dati;
        if (s.fase !== "gioco" || (mimo && (g.id === r.protagonista || r.trovate[g.id]))) return chiuso;
        const parola = testo(a);
        if (!chiave(parola)) return { errore: "Scrivi una risposta." };
        r.risposte[g.id] = parola;
        if (!mimo) return { ok: true, fatto: pronto(s, "risposte", true) };
        const esatta = chiave(parola) === chiave(r.spunto);
        if (esatta) r.trovate[g.id] = true;
        return { ok: true, esatta, fatto: pronto(s, "trovate") };
      },
      fineFase(s) {
        const r = s.round.dati;
        r.soluzione = mimo ? r.spunto : r.risposte[r.protagonista] || "";
        const altri = pubblico(s);
        let giuste = 0;
        for (const { id } of altri) {
          if (r.soluzione && chiave(r.risposte[id]) === chiave(r.soluzione)) {
            giuste++;
            r.trovate[id] = true;
            s.round.punti[id] = 100;
          }
        }
        s.round.punti[r.protagonista] = giuste ? Math.round(100 * giuste / altri.length) : 0;
        return true;
      },
      vista(s, chi) {
        const r = s.round.dati;
        const out = vista(s, chi);
        out.fatti = Object.keys(mimo ? r.trovate : r.risposte).length;
        if (svelato(s)) {
          out.soluzione = r.soluzione;
          out.risposte = presenti(s).filter(({ id }) => mimo ? r.trovate[id] : r.risposte[id])
            .map(({ id }) => ({ id, testo: r.risposte[id], giusta: id === r.protagonista || !!r.trovate[id] }));
        }
        return out;
      },
    };
  }

  return {
    chi_di_noi: {
      minGiocatori: 3,
      inizia,
      azione(s, d, g, a) {
        if (s.fase !== "gioco") return chiuso;
        if (a.voto === g.id || !presenti(s).some(p => p.id === a.voto)) return { errore: "Scegli un altro giocatore." };
        s.round.dati.voti[g.id] = a.voto;
        return { ok: true, fatto: pronto(s, "voti", true) };
      },
      fineFase(s) {
        const r = s.round.dati;
        const gruppo = presenti(s);
        r.esito = gruppo.map(({ id }) => {
          const voti = gruppo.filter(g => r.voti[g.id] === id).length;
          s.round.punti[id] = 25 * voti;
          return { id, voti };
        }).sort((a, b) => b.voti - a.voti);
        return true;
      },
      vista(s, chi) {
        const r = s.round.dati;
        const out = { ...vista(s, chi), fatti: Object.keys(r.voti).length };
        if (svelato(s)) out.voti = r.esito;
        return out;
      },
    },
    processo: {
      ...tribunale,
      azione(s, d, g, a) {
        if (s.fase !== "gioco") return tribunale.azione(s, d, g, a);
        if (g.id !== s.round.dati.protagonista) return chiuso;
        const difesa = testo(a);
        if (!difesa) return { errore: "Scrivi la tua difesa." };
        s.round.dati.risposte[g.id] = difesa;
        return { ok: true, fatto: true };
      },
      fineFase(s, d, { ora }) {
        if (s.fase === "gioco") {
          fase(s, "vota", ora, d.secondiVoto ?? 20);
          return false;
        }
        return tribunale.fineFase(s);
      },
    },
    non_ridere: giuria(["Ho riso", "Impassibile"]),
    intesa: indovinello(false),
    mimo: indovinello(true),
    storia: {
      minGiocatori: 2,
      inizia,
      azione(s, d, g, a) {
        if (s.fase !== "gioco" || g.id !== s.round.dati.protagonista) return chiuso;
        const frase = testo(a);
        if (!frase) return { errore: "Scrivi una frase." };
        s.round.dati.risposte[g.id] = frase;
        s.round.punti[g.id] = 30;
        return { ok: true, fatto: true };
      },
      fineFase(s, d, { ora }) {
        const r = s.round.dati;
        const prossimo = r.ordine.findIndex((id, i) => i > r.turno && attivi(s).some(g => g.id === id));
        if (prossimo < 0) return true;
        r.turno = prossimo;
        r.protagonista = r.ordine[prossimo];
        fase(s, "gioco", ora, d.secondi);
        return false;
      },
      vista(s, chi) {
        const r = s.round.dati;
        const risposte = r.ordine.filter(id => r.risposte[id]).map(id => ({ id, testo: r.risposte[id] }));
        return { ...vista(s, chi), turno: r.turno, totale: r.ordine.length, risposte, fatti: risposte.length };
      },
    },
  };
}
