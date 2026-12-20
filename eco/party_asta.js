// Asta al ribasso. Il codice del turno lega ogni invio alla sua fase anche
// dopo riconnessioni e ritrasmissioni HTTP. Tutto lo stato è serializzabile.
const chiave = x => x.toLowerCase().normalize("NFD").replace(/\p{M}/gu, "");
const durata = (n, base) => 1000 * (Number.isInteger(n) && n >= 5 && n <= 120 ? n : base);
const errore = errore => ({ errore });

function fase(s, nome, ora, ms) {
  const r = s.round.dati;
  r.turno = [s.iniziata, s.indice, nome, r.passaggi, r.offerta].join("/");
  s.fase = nome;
  s.scadenza = ora + ms;
}

export const asta = {
  minGiocatori: 4,
  async inizia(s, d, { ora, servizi, rnd }) {
    const presenti = s.giocatori.filter(g => !g.uscito);
    // L'ordine di ingresso determina i lati del tavolo. Non si sposta nessuno
    // se un telefono perde momentaneamente la connessione.
    s.squadreAsta ??= ["Sole", "Luna"].map((nome, i) => ({
      nome, punti: 0, membri: presenti.filter((_, n) => n % 2 === i).map(g => g.id),
    }));
    const giro = s.storia.filter(r => r.tipo === "asta").length;
    const capitani = [], portavoce = [];
    for (const squadra of s.squadreAsta) {
      const membri = squadra.membri.filter(id => presenti.some(g => g.id === id));
      if (membri.length < 2) throw Error("Serve una coppia per squadra.");
      const attivi = membri.filter(id => presenti.some(g => g.id === id && g.online !== false));
      const ruoli = attivi.length >= 2 ? attivi : membri;
      capitani.push(ruoli[giro % ruoli.length]);
      portavoce.push(ruoli[(giro + 1) % ruoli.length]);
    }
    const e = await servizi.enigma({ usati: s.usati, lingua: s.lingua, difficolta: d.difficolta ?? "facile", rnd });
    if (!e?.parola) throw Error("Mancano le parole per l’asta.");
    s.usati.push(e.id);
    s.round.dati = {
      parola: e.parola, forme: [e.parola, ...(e.forme || [])].map(chiave),
      capitani, portavoce, tocca: giro % 2, offerta: null, passaggi: 0, banco: null,
      massimo: Number.isInteger(d.massimo) ? Math.min(5, Math.max(2, d.massimo)) : 5,
      indizi: [], risposta: null, vince: null,
    };
    fase(s, "scelta", ora, durata(d.secondiOfferta, 15));
  },
  azione(s, d, g, a, { ora }) {
    const r = s.round.dati;
    if (!r.turno || a.scelta !== r.turno || ora >= s.scadenza) return errore("Turno concluso. Guarda la TV.");
    if (s.fase === "scelta") {
      if (r.capitani[r.tocca] !== g.id) return errore("Ora tocca all’altro capitano.");
      if (a.testo === "passo") return { fatto: true };
      if (typeof a.testo !== "string" || !/^[1-5]$/.test(a.testo) || +a.testo >= (r.offerta ?? r.massimo + 1)) return errore("Scegli un numero più basso.");
      r.offerta = +a.testo;
      r.banco = r.tocca;
      if (r.passaggi || r.offerta === 1) return { fatto: true };
      r.tocca = 1 - r.tocca;
      fase(s, "scelta", ora, durata(d.secondiOfferta, 15));
      return { ok: true };
    }
    const testo = typeof a.testo === "string" ? a.testo.normalize("NFC").trim() : "";
    if (s.fase === "gioco") {
      if (g.id !== r.capitani[r.banco]) return errore("Scrive il capitano che ha vinto l’asta.");
      const indizi = testo.split(/\s+/);
      if (indizi.length > r.offerta || !indizi.every(x => /^[a-zàèéìòù]{1,22}$/i.test(x))) {
        return errore("Usa solo parole separate da spazi, entro la tua offerta.");
      }
      const frase = chiave(indizi.join(""));
      if (r.forme.some(f => f && frase.includes(f))) return errore("La soluzione non può fare parte degli indizi.");
      r.indizi = indizi;
      return { fatto: true };
    }
    if (s.fase === "ultima") {
      if (g.id !== r.portavoce[r.banco]) return errore("Risponde solo il portavoce.");
      if (!/^[\p{L}’' -]{1,40}$/u.test(testo)) return errore("Scrivi la soluzione.");
      r.risposta = testo;
      return { fatto: true };
    }
    return errore("Asta terminata.");
  },
  fineFase(s, d, { ora }) {
    const r = s.round.dati;
    if (s.fase === "scelta") {
      if (r.banco !== null) {
        fase(s, "gioco", ora, durata(d.secondi, 35));
        return false;
      }
      // Se il primo passa senza offrire, l'altro può aprire l'asta da solo.
      if (++r.passaggi === 1) {
        r.tocca = 1 - r.tocca;
        fase(s, "scelta", ora, durata(d.secondiOfferta, 15));
        return false;
      }
    }
    if (s.fase === "gioco" && r.indizi.length) {
      fase(s, "ultima", ora, durata(d.secondiRisposta, 25));
      return false;
    }
    if (r.banco !== null) {
      const esatta = r.risposta && r.forme.includes(chiave(r.risposta));
      r.vince = esatta ? r.banco : 1 - r.banco;
      const squadra = s.squadreAsta[r.vince];
      const premio = Number.isInteger(d.punti?.vittoria) ? Math.max(0, Math.min(1000, d.punti.vittoria)) : 100;
      for (const id of squadra.membri) s.round.punti[id] = premio;
    }
    r.turno = null;
    return true;
  },
  vista(s, chi) {
    const r = s.round.dati;
    const fine = ["svela", "classifica"].includes(s.fase);
    const capitano = chi && !chi.uscito && r.capitani.includes(chi.id);
    return {
      capitani: r.capitani, portavoce: r.portavoce, tocca: r.tocca,
      massimo: r.massimo, offerta: r.offerta, banco: r.banco, indizi: r.indizi,
      turno: r.turno,
      ...(fine || capitano ? { parola: r.parola } : {}),
      ...(fine ? { risposta: r.risposta, vince: r.vince } : {}),
    };
  },
};
