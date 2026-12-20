// Costruisce i due lati del tavolo dai soli dati inviati al dispositivo.
(() => {
  "use strict";
  const attiva = st => st.round?.tipo === "asta" && ["scelta", "gioco", "ultima"].includes(st.fase);
  function occorrono(st) {
    if (st.serata.id !== "asta") return 0;
    const connessi = [0, 0];
    st.giocatori.forEach((g, i) => { if (g.online) connessi[i % 2]++; });
    return Math.max(0, 2 - connessi[0]) + Math.max(0, 2 - connessi[1]);
  }
  const quanti = n => n === 1 ? "un indizio" : n + " indizi";
  function vista(st, me, esc) {
    const r = st.round, tv = !me, fine = st.fase === "svela";
    const squadre = st.squadreAsta;
    const nome = id => esc(st.giocatori.find(g => g.id === id)?.nome ?? "Assente");
    const lato = me ? squadre.findIndex(x => x.membri.includes(me.id)) : -1;
    const squadra = i => esc(squadre[i].nome);
    const cap = i => nome(r.capitani[i]);
    const note = x => '<p class="at-nota">' + x + '</p>';
    if (r?.attesa) {
      const titolo = fine ? "Round sospeso" : "Aspettiamo la squadra " + esc(r.attesa);
      const testo = fine ? "Nessun punto assegnato." : "Servono due telefoni collegati per squadra. Riapri la serata sullo stesso telefono.";
      return `<section class="${tv ? "corpo" : ""} at-scena at-asta"><h2 class="s">${titolo}</h2>${note(testo)}</section>`;
    }
    const indizi = r?.indizi?.length ? '<div class="piste">' + r.indizi.map(x => '<b class="pan">' + esc(x) + '</b>').join("") + '</div>' : "";
    const scrivi = (invito, azione, max) => `<input class="campo" id="testo" type="text" maxlength="${max}" autocorrect="off" autocomplete="off" enterkeyhint="send" spellcheck="false"
      placeholder="${invito}" aria-label="${invito}"><button class="btn" data-az="manda" data-turno="${esc(r.turno)}">${azione}</button>`;
    let tag = "", titolo = "", corpo = "";
    if (st.fase === "fine") {
      tag = "L’asta delle parole · Fine serata";
      const [a,b] = squadre;
      titolo = a.punti === b.punti ? "Parità tra Sole e Luna" : "Vince la squadra " + squadra(+(a.punti < b.punti)) + "!";
    } else if (fine) {
      tag = r.vince == null ? "Nessuna offerta" : "Vince la squadra " + squadra(r.vince);
      titolo = esc(r.parola);
      corpo = indizi + note(r.vince == null ? "L’asta si chiude senza punti." :
        !r.indizi.length ? "Tempo scaduto senza indizi." :
        !r.risposta ? "Tempo scaduto senza risposta." :
        r.vince === r.banco ? nome(r.portavoce[r.banco]) + " ha indovinato!" : "La risposta era «" + esc(r.risposta) + "».");
    } else {
      const i = st.fase === "scelta" ? r.tocca : r.banco;
      const capitano = me?.id === r.capitani[i];
      const segreto = r.parola && !tv ? `<details class="pan"><summary>Solo per te · Mostra la parola</summary><div class="s">${esc(r.parola)}</div></details>` : "";
      tag = tv ? "Squadra " + squadra(i) : "Squadra " + squadra(lato) + (r.capitani[lato] === me.id ? " · Capitano" : "");
      if (st.fase === "scelta") {
        titolo = r.banco == null ? "Chi apre l’asta?" : squadra(r.banco) + " offre " + quanti(r.offerta);
        const limite = r.offerta ? r.offerta - 1 : r.massimo;
        corpo = segreto;
        if (capitano) {
          const tasto = (x, etichetta) => `<button class="btn${x === "passo" ? " chiaro" : ""}" data-az="offerta" data-turno="${esc(r.turno)}" data-num="${x}">${etichetta}</button>`;
          corpo += note("Quanti indizi ti bastano?") + '<div class="rilanci">' +
            Array.from({length: limite}, (_, k) => tasto(limite - k, limite - k)).join("") + "</div>" + tasto("passo", "Passo");
        } else {
          corpo += note(`Tocca a <b class="oro">${cap(i)}</b> · fino a ${quanti(limite)}`);
        }
      } else if (st.fase === "gioco") {
        titolo = "Aggiudicata per " + quanti(r.offerta);
        corpo = capitano ? segreto + note("Scrivi gli indizi tutti insieme, separati da spazi. La soluzione è vietata.") +
          scrivi("Fino a " + quanti(r.offerta), "Mostra sulla TV", 120) :
          note(cap(i) + " sta scrivendo. " + nome(r.portavoce[i]) + " darà la risposta.");
      } else {
        titolo = tv ? "Una sola risposta" : lato === i ? "Tocca alla tua squadra" : "Riusciranno a indovinare?";
        corpo = indizi + (me?.id === r.portavoce[i] ?
          note("Sei il portavoce. Consultatevi, poi conferma la soluzione.") + scrivi("La vostra risposta", "Conferma la risposta", 40) :
          note("Risponde " + nome(r.portavoce[i]) + " per la squadra " + squadra(i) + "."));
      }
    }
    const lati = tv || st.fase === "fine" ? '<div class="lati">' + squadre.map((x, i) => {
      const acceso = !r ? x.punti > squadre[1-i].punti : i === (fine ? r.vince : st.fase === "scelta" ? r.tocca : r.banco);
      const nomi = x.membri.filter(id => st.giocatori.some(g => g.id === id));
      return `<div class="pan lato${acceso ? " acceso" : ""}">
        <div class="s">${squadra(i)} <b>${x.punti}</b></div>
        ${r ? '<b>Capitano · ' + cap(i) + '</b>' : ''}
        <p>${nomi.filter(id => id !== r?.capitani[i]).map(nome).join(' · ')}</p>
      </div>`;
    }).join("") + '</div>' : "";
    return `<section class="${tv ? "corpo" : ""} at-scena at-asta">
      <div class="tag">${tag}</div><h2 class="s">${titolo}</h2>${corpo}${lati}</section>`;
  }
  window.astaParty = { attiva, occorrono, vista };
})();
