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

// Il lato del tavolo dipende dall'ordine di ingresso, anche se qualcuno
// perde la connessione. Una squadra iniziata resta la stessa fino al podio.
function squadre(s) {
  const presenti = s.giocatori.filter(g => !g.uscito);
  return s.squadreAsta ?? ["Sole", "Luna"].map((nome, i) => ({
    nome, punti: 0, membri: presenti.filter((_, n) => n % 2 === i).map(g => g.id),
  }));
}

const attivi = (s, squadra) => s.giocatori.filter(g =>
  !g.uscito && g.online !== false && squadra.membri.includes(g.id));

export function latoAssente(s) {
  return squadre(s).find(x => attivi(s, x).length < 2)?.nome ?? null;
}

// I contatori del tavolo sopravvivono alle rivincite, a differenza dei punti.
// Prima si dà il timone a chi l'ha avuto meno, poi la risposta a chi è
// rimasto in panchina. In cinque per lato tutti partecipano entro tre aste.
function distribuisci(s, ora) {
  const r = s.round.dati;
  const giro = s.asteAperte ?? s.storia.filter(x => x.tipo === "asta").length;
  r.tocca = giro % 2;
  for (const squadra of s.squadreAsta) {
    const seduti = attivi(s, squadra);
    // A parità di turni cambia anche chi inaugura la rivincita (tre per lato).
    const offset = (s.rivinciteAsta || 0) % seduti.length;
    const gruppo = seduti.slice(-offset).concat(seduti.slice(0, -offset));
    const cap = g => g.capitanoAsta || 0;
    const voce = g => g.voceAsta || 0;
    const totale = g => cap(g) + voce(g);
    const capitano = gruppo.sort((a,b) => cap(a) - cap(b) || totale(a) - totale(b)).shift();
    const portavoce = gruppo.sort((a,b) => totale(a) - totale(b) || voce(a) - voce(b))[0];
    capitano.capitanoAsta = cap(capitano) + 1;
    portavoce.voceAsta = voce(portavoce) + 1;
    r.capitani.push(capitano.id);
    r.portavoce.push(portavoce.id);
  }
  s.asteAperte = giro + 1;
  delete r.attesa;
  fase(s, "scelta", ora, r.tempoOfferta);
}

// Solo prima che la parola venga mostrata. A turno iniziato nessuno può
// cambiare capitano o ottenere il segreto di un altro telefono.
export function riprendiAsta(s, ora) {
  if (s.fase !== "scelta" || s.round?.tipo !== "asta" || !s.round.dati.attesa || latoAssente(s)) return false;
  distribuisci(s, ora);
  return true;
}

export const asta = {
  minGiocatori: 4,
  async inizia(s, d, { ora, servizi, rnd }) {
    s.squadreAsta ??= squadre(s);
    const e = await servizi.enigma({ usati: s.usati, lingua: s.lingua, difficolta: d.difficolta ?? "facile", rnd });
    if (!e?.parola) throw Error("Mancano le parole per l’asta.");
    s.usati.push(e.id);
    const r = s.round.dati = {
      parola: e.parola, forme: [e.parola, ...(e.forme || [])].map(chiave),
      capitani: [], portavoce: [], offerta: null, passaggi: 0, banco: null,
      massimo: Number.isInteger(d.massimo) ? Math.min(5, Math.max(2, d.massimo)) : 5,
      indizi: [], risposta: null, vince: null, tempoOfferta: durata(d.secondiOfferta, 15),
    };
    r.attesa = latoAssente(s);
    if (!r.attesa) return distribuisci(s, ora);
    // Piccola finestra di rientro se una coppia si è scollegata durante
    // la presentazione o fra due round. Nessuna offerta automatica.
    s.fase = "scelta";
    s.scadenza = ora + 20000;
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
    if (r.attesa) return !riprendiAsta(s, ora);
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
    if (r.attesa) return { attesa: latoAssente(s) || r.attesa };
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
