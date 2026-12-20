// Viste dei giochi di gruppo. Il server consegna a ogni schermo la sua parte.
(() => {
  "use strict";
  const etichette = {
    chi_di_noi: "Chi di noi?", processo: "Processo stellare", mimo: "Mimo cosmico",
    intesa: "Quanto mi conosci?", storia: "La storia infinita", non_ridere: "Non ridere",
  };

  function vista(st, me, esc) {
    const r = st.round;
    if (!r || !Object.prototype.hasOwnProperty.call(etichette, r.tipo)) return "";
    const tv = !me, fine = st.fase === "svela";
    const nome = id => esc(st.giocatori.find(g => g.id === id)?.nome ?? "Ospite");
    const chi = nome(r.protagonista);
    const mio = !tv && me.id === r.protagonista;
    const spunto = esc(r.spunto);
    const nota = testo => `<p class="at-nota">${testo}</p>`;
    const scena = (titolo, contenuto, tag = etichette[r.tipo]) =>
      `<section class="${tv ? "corpo" : ""} at-scena at-${r.tipo}${fine ? " at-finale" : ""}">
        <div class="tag">${tag}</div><h2 class="s">${titolo}</h2>${contenuto}
      </section>`;
    const progresso = (azione, totale = st.giocatori.length) => {
      const fatti = r.fatti || 0;
      return `<div class="at-progresso" role="status">${azione} · ${fatti} su ${totale}
        <div aria-hidden="true">${Array.from({ length: totale }, (_, i) =>
          `<i class="${i < fatti ? "acceso" : ""}"></i>`).join("")}</div></div>`;
    };
    const scrivi = (invito, pulsante = "Invia") =>
      `<input class="campo" id="testo" type="text" maxlength="60" autocomplete="off" enterkeyhint="send"
        placeholder="${invito}" aria-label="${invito}"><button class="btn" data-az="manda">${pulsante}</button>`;
    const opzione = (label, azione, id, attiva) =>
      `<button class="pan scelta${attiva ? " su" : ""}" aria-pressed="${attiva}" data-az="${azione}"
        data-${azione === "voto" ? "id" : "i"}="${esc(id)}">${label}${attiva ? ' <span aria-hidden="true">✓</span>' : ""}</button>`;
    const dueScelte = () => `<div class="at-opzioni">${r.opzioni.map((x, i) =>
      opzione(esc(x), "scelta", i, r.scelta === i)).join("")}</div>`;
    const verdetto = () => {
      const [a, b] = r.conteggi;
      if (!a && !b) return nota("Nessuna preferenza espressa.");
      return `<div class="at-esito">${r.opzioni.map((x, i) =>
        `<div class="pan${r.conteggi[i] === Math.max(a, b) ? " oro" : ""}">${esc(x)} <b>${r.conteggi[i]}</b></div>`).join("")}</div>`;
    };
    const risposte = r.risposte || [];
    const elenco = (voci, render) => `<ol class="at-elenco">${voci.map((x, i) =>
      `<li class="pan">${render(x, i)}</li>`).join("")}</ol>`;

    switch (r.tipo) {
      case "chi_di_noi": {
        if (fine) {
          const voti = (r.voti || []).filter(x => x.voti).sort((a, b) => b.voti - a.voti);
          return scena(spunto, voti.length ? elenco(voti, x =>
            `<span>${nome(x.id)}</span><b class="${x.voti === voti[0].voti ? "oro" : "smo"}">${x.voti} ${x.voti === 1 ? "voto" : "voti"}</b>`)
            : nota("Nessun voto espresso."));
        }
        if (tv) return scena(spunto, nota("Scegliete un nome in segreto.") + progresso("Voti"));
        const altri = st.giocatori.filter(g => g.id !== me.id);
        return scena(spunto, nota(r.mioVoto ? "Voto registrato" : "Vota in segreto.") +
          `<div class="at-opzioni">${altri.map(g => opzione(esc(g.nome), "voto", g.id, g.id === r.mioVoto)).join("")}</div>`);
      }
      case "processo": {
        const difesa = r.difesa ? `<blockquote class="pan">«${esc(r.difesa)}»</blockquote>` : "";
        if (fine) return scena(spunto, difesa + verdetto(), "Verdetto · " + chi);
        if (st.fase === "vota") return scena(spunto, difesa +
          (tv ? nota("La giuria vota in segreto.") + progresso("Voti", st.giocatori.length - 1)
            : mio ? nota("La giuria sta decidendo.") : dueScelte()), "Giuria · " + chi);
        return scena(spunto, mio
          ? nota("Difenditi a voce fino allo scadere, oppure invia un alibi per passare subito al voto.") + scrivi("Il tuo alibi", "Concludi la difesa")
          : nota(`La parola a <b class="oro">${chi}</b>. Poi tocca alla giuria.`), "Alla sbarra · " + chi);
      }
      case "non_ridere": {
        if (fine) return scena(spunto, verdetto(), "In scena · " + chi);
        return scena(spunto, tv ? nota("Chi riesce a restare serio?") + progresso("Risposte", st.giocatori.length - 1)
          : mio ? nota("Tocca a te. Cerca di far ridere il pubblico!")
            : nota("Guarda lo spettacolo e rispondi con sincerità.") + dueScelte(), "In scena · " + chi);
      }
      case "mimo": {
        if (fine) return scena(spunto, risposte.length
          ? nota("Soluzioni corrette") + elenco(risposte, x => `<span>${nome(x.id)}</span><b class="cia">✓</b>`)
          : nota("Il mistero è rimasto intatto."), "Il mimo · " + chi);
        if (tv) return scena(`${chi} mima in silenzio`, nota("Indovinate dal telefono, senza suggerire la risposta.") +
          progresso("Soluzioni trovate", st.giocatori.length - 1));
        if (mio) return scena("Mima senza parlare", nota("Tieni lo schermo al riparo dagli altri.") +
          `<details class="pan"><summary>Il tuo segreto</summary><div class="s">${spunto}</div></details>`);
        return scena(`Cosa mima ${chi}?`, r.trovata ? nota("Hai indovinato! Tienilo per te fino alla fine.") :
          (r.mia ? nota(`«${esc(r.mia)}» · Riprova`) : "") + scrivi("La tua soluzione"));
      }
      case "intesa": {
        if (fine) return scena(r.soluzione ? `${chi} ha scritto «${esc(r.soluzione)}»` : `${chi} ha passato`,
          elenco(risposte.filter(x => x.id !== r.protagonista), x =>
            `<b class="oro">${nome(x.id)}</b><span>${esc(x.testo)}</span>${x.giusta ? '<b class="cia" aria-label="In sintonia">✓</b>' : ""}`));
        return scena(spunto, tv ? nota(`Cosa risponderà <b class="oro">${chi}</b>?`) + progresso("Risposte")
          : nota(mio ? "Rispondi per te, senza dirlo ad alta voce." : `Prova a scrivere la stessa risposta di ${chi}.`) +
            (r.mia ? nota(`Hai scritto «${esc(r.mia)}»`) : "") + scrivi("Una risposta breve"));
      }
      case "storia": {
        const turno = fine ? "La storia infinita" : `Capitolo ${r.turno + 1} di ${r.totale} · ${chi}`;
        const righe = tv || fine ? risposte : risposte.slice(-2);
        const racconto = righe.length ? elenco(righe, (x, i) =>
          `<b class="oro">${risposte.length - righe.length + i + 1}</b><span>${esc(x.testo)}</span>`) : "";
        return scena(spunto, racconto + (fine ? (righe.length ? "" : nota("Una pagina ancora tutta da scrivere."))
          : mio ? scrivi("Aggiungi una frase", "Passa la penna") : nota(`Scrive ${chi}…`)), turno);
      }
    }
  }

  window.attivitaParty = {
    tv: (st, esc) => vista(st, null, esc),
    tel: (st, me, esc) => vista(st, me, esc),
  };
})();
