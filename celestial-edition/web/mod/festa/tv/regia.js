// Regia del tabellone. Nessun dato privato del telefono, nessun servizio vocale remoto.
(() => {
  "use strict";
  // Identificativi stabili per i doppiatori. Aggiungere solo le registrazioni disponibili
  // a clip (es. "inizio-1"). Il relativo file è /party/voci/inizio-1.mp3.
  const clip = new Set();
  const copione = {
    sala: ["Aprite la porta alle stelle.", "Scegliete il vostro posto nel cielo.", "La notte è vostra."],
    arrivo: ["C’è una nuova stella in sala!", "Fate spazio nella costellazione.", "Un applauso di benvenuto!", "Ecco un’altra mente da decifrare."],
    inizio: ["Io sono Surrexi. Si va in scena!", "Luci basse, menti accese. Si parte!", "Benvenuti nella mia costellazione.", "Dichiaro aperti i giochi!"],
    astaIndizi: ["Aggiudicata! Adesso scegliete bene le parole."],
    astaRisposta: ["Consultatevi, la risposta è una sola."],
    asta: ["Quante parole vi bastano?", "Capitani, occhio al rilancio!", "Chi osa offrire di meno?"],
    indovina: ["Una parola sola. Quante strade per trovarla?", "L’indizio più piccolo può aprire la porta.", "Guardate tra le righe.", "Chi trova la parola nascosta?"],
    telepatia: ["Sintonizziamo i pensieri.", "Per un istante pensate come chi vi sta accanto.", "Niente suggerimenti, neanche con gli occhi!", "Vediamo chi vi legge nel pensiero."],
    impostore: ["Qualcuno dovrà inventarsi tutto.", "Fidatevi del vostro intuito.", "Chi avrà la faccia da poker?", "Qui persino il silenzio è sospetto."],
    traditore: ["Qualcuno ha provato a farvi cambiare idea.", "Ripensate alle conversazioni di stasera.", "C’è un secondo fine in questa sala.", "Chi vi ha fatto dubitare?"],
    smascherato: ["Avete visto giusto!", "Bel lavoro di squadra.", "La maschera è caduta!", "Tutto viene a galla."],
    scrivi_vota: ["In punta di penna, via!", "Datemi una frase da incorniciare.", "Avete una riga per fare la storia.", "È il momento delle grandi firme."],
    momento: ["Ora il palco è vostro.", "Un piccolo intermezzo, se vi va.", "Chi ha voglia di entrare in scena?", "Da qui in poi si improvvisa."],
    chi_di_noi: ["Guardatevi bene intorno.", "Vediamo se vi conoscete davvero.", "A chi state pensando?", "Il primo nome che viene in mente…"],
    processo: ["Silenzio in aula!", "La corte delle stelle è riunita.", "Adesso voglio sentire la difesa.", "Che si apra il dibattimento!"],
    mimo: ["La parola passa alle mani.", "Una scena da cinema muto!", "La vostra voce si prende una pausa.", "Parlate con gli occhi."],
    intesa: ["Quanto vi conoscete?", "Entrate per un attimo nella mente di un’altra persona.", "Ci sarà sintonia?", "Scommettiamo che vi sorprenderete?"],
    storia: ["C’era una volta… tocca a voi!", "Lasciate spazio al colpo di scena.", "Apriamo un libro ancora da scrivere.", "Date un seguito all’impossibile."],
    non_ridere: ["Facce serie, se ci riuscite.", "Allenate i muscoli del sorriso.", "Una risata è in agguato.", "Siate serissimi. Io ci provo."],
    disegno: ["Tela pronta. Sotto con i capolavori!", "Basta un tratto per dare un’idea.", "La galleria delle stelle apre le porte.", "Artisti, a voi la tela."],
    voto: ["A voi la scelta.", "Un voto può cambiare tutto.", "È il vostro verdetto.", "Le urne sono aperte.", "La giuria siete voi."],
    ultima: ["Scoperto! C’è ancora una possibilità.", "Ultima occasione per salvarti.", "Ora ti serve la parola esatta."],
    svela: ["Via il sipario!", "È il momento della verità.", "Ecco cosa è successo.", "Guardate il tabellone.", "Mistero svelato!"],
    uguali: ["Avete scritto tutti la stessa cosa!", "Una sola parola per tutte queste menti!", "Sintonia perfetta. Come avete fatto?"],
    bluff: ["Ve l’ha fatta sotto il naso!", "Questo bluff merita una cornice.", "La maschera ha retto fino alla fine."],
    rimonta: ["Che sorpasso! Abbiamo una nuova stella in testa.", "Cambio al vertice!", "La vetta ha un nuovo nome.", "La classifica si è capovolta!"],
    pareggio: ["In cima c’è posto per più di una stella.", "Parità in vetta!", "Che equilibrio in testa alla gara."],
    ultimo: ["Ultimo atto. Dateci tutto!", "Un ultimo giro sotto le stelle.", "Ci siamo. È la volata finale."],
    fine: ["Giù il sipario. Un applauso per tutta la sala!", "Grazie per aver acceso il mio cielo.", "Che serata! Vi aspetto alla rivincita.", "Le luci si spengono, i ricordi restano."],
  };
  const mazzi = new Map();
  function pesca(tipo) {
    const mazzo = mazzi.get(tipo) || { rimasti: [] };
    if (!mazzo.rimasti.length) {
      mazzo.rimasti = copione[tipo].map((_, i) => i);
      for (let i = mazzo.rimasti.length - 1; i > 0; i--) {
        const j = Math.floor(Math.random() * (i + 1));
        [mazzo.rimasti[i], mazzo.rimasti[j]] = [mazzo.rimasti[j], mazzo.rimasti[i]];
      }
      if (mazzo.rimasti.at(-1) === mazzo.ultima) mazzo.rimasti.reverse();
      mazzi.set(tipo, mazzo);
    }
    const i = mazzo.ultima = mazzo.rimasti.pop();
    return { id: tipo + "-" + (i + 1), testo: copione[tipo][i] };
  }

  // Piccolo carillon pentatonico. Il guadagno comune permette di interrompere anche
  // le note già programmate se si salta il turno mentre suona la sigla.
  const melodie = {
    arrivo: [7, 14], inizio: [0, 7, 12, 16, 19, 26, 24],
    voto: [-5, 2, 7], ultima: [-5, 2], svela: [0, 12, 19],
    rimonta: [7, 12, 16, 19], ultimo: [0, 7, 14, 19], fine: [0, 4, 7, 12, 16, 19, 24, 31],
  };
  let contesto, uscita, audio, frase, barra, suono, voce, testo, scadenza;
  let muto = parent.CE?.S?.sound===false, sbloccato = false, sintesi = false;
  const sintetizzatore = window.speechSynthesis;
  const italiana = () => sintetizzatore?.getVoices().find(v => v.localService && /^it(-|$)/i.test(v.lang));
  let saluto;
  function interrompi() {
    clearTimeout(saluto);
    if (uscita) { uscita.disconnect(); uscita = null; }
    if (audio) { audio.pause(); audio = null; }
    if (frase) { sintetizzatore.cancel(); frase = null; }
  }
  function suona(tipo) {
    if (!contesto || !melodie[tipo] || contesto.state === "closed") return;
    uscita = contesto.createGain();
    uscita.connect(contesto.destination);
    // Il rullo anticipa il vincitore. La coda di applausi è rumore filtrato,
    // condiviso dalle singole percussioni e fermato dal comando Silenzia.
    const ritardo = tipo === "fine" && !riduci.matches ? 3 : 0;
    if (tipo === "fine") {
      const colpo = contesto.createBuffer(1, Math.ceil(contesto.sampleRate * .19), contesto.sampleRate);
      const dati = colpo.getChannelData(0);
      for (let k=0; k<dati.length; k++) dati[k] = (Math.random()*2-1) * (1-k/dati.length)**4;
      function battito(tempo, hz, volume) {
        const fonte = contesto.createBufferSource(), filtro = contesto.createBiquadFilter(), livello = contesto.createGain();
        fonte.buffer = colpo;
        filtro.type = "bandpass";
        filtro.frequency.value = hz;
        livello.gain.value = volume;
        fonte.connect(filtro).connect(livello).connect(uscita);
        fonte.start(contesto.currentTime + tempo);
      }
      for (let t=.2; t<ritardo-.08; t+=.16-t*.04) battito(t, 480+t*110, .1+t*.055);
      for (let i=0; i<72; i++) {
        const t = Math.random()*2.2;
        battito(ritardo+t, 950+Math.random()*1200, .085*(1-t/2.3));
      }
    }
    melodie[tipo].forEach((n, i) => {
      const t = contesto.currentTime + ritardo + i * (tipo === "voto" ? .26 : .12);
      const osc = contesto.createOscillator(), inviluppo = contesto.createGain();
      osc.frequency.value = 293.665 * 2 ** (n / 12);
      inviluppo.gain.setValueAtTime(0, t);
      inviluppo.gain.linearRampToValueAtTime(.052, t + .02);
      inviluppo.gain.exponentialRampToValueAtTime(.0001, t + 1.05);
      osc.connect(inviluppo).connect(uscita);
      osc.start(t);
      osc.stop(t + 1.06);
    });
  }
  function parla(battuta) {
    const v = sintesi && italiana();
    if (!v) return;
    frase = new SpeechSynthesisUtterance(battuta.testo);
    frase.voice = v;
    frase.lang = v.lang;
    sintetizzatore.speak(frase);
  }
  function recita(battuta) {
    if (!clip.has(battuta.id)) return parla(battuta);
    const registrazione = audio = new Audio("/party/voci/" + battuta.id + ".mp3");
    registrazione.play().catch(() => { if (registrazione === audio) parla(battuta); });
  }
  function attiva() {
    if (muto || !barra) return;
    sbloccato = true;
    try {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (AC) contesto ||= new AC();
      if (contesto?.state === "suspended") contesto.resume().catch(() => {});
    } catch { /* Il tabellone resta leggibile anche senza audio. */ }
    aggiornaTasti();
  }
  function aggiornaTasti() {
    suono.textContent = "Effetti " + (muto || !sbloccato ? "off" : "on");
    suono.setAttribute("aria-pressed",String(!muto&&sbloccato));
    voce.hidden = !italiana();
    voce.textContent = "Voce locale " + (sintesi ? "✓" : "");
    voce.setAttribute("aria-pressed", String(sintesi));
  }
  function monta() {
    barra = document.createElement("aside");
    barra.id = "regia";
    barra.setAttribute("aria-label", "Regia TV");
    barra.innerHTML = '<div><button type="button"></button><button type="button" title="Voce sintetica italiana del dispositivo"></button></div><p role="status"><b>Surrexi</b> <span></span></p>';
    document.body.append(barra);
    [suono, voce] = barra.querySelectorAll("button");
    testo = barra.querySelector("span");
    // Sul primo gesto la TV sblocca il suono. Su questi due pulsanti lo facciamo direttamente.
    for (const evento of ["pointerdown", "keydown"]) barra.addEventListener(evento, e => e.stopPropagation());
    suono.onclick = () => {
      muto = sbloccato && !muto;
      if (muto) { sintesi=false; interrompi(); }
      else attiva();
      aggiornaTasti();
    };
    voce.onclick = () => {
      sintesi = !sintesi;
      if (sintesi) { muto = false; attiva(); }
      if (frase) { sintetizzatore.cancel(); frase = null; }
      aggiornaTasti();
    };
    sintetizzatore?.addEventListener?.("voiceschanged", aggiornaTasti);
    document.addEventListener("visibilitychange", () => { if (document.hidden) interrompi(); });
    window.addEventListener("pagehide",()=>{interrompi();contesto?.close?.().catch(()=>{})},{once:true});
    aggiornaTasti();
  }

  let precedente, chiave;
  const riduci = parent.CE?.S?.reduce?{matches:true}:matchMedia("(prefers-reduced-motion: reduce)");
  function evidenzia(el, ritardo = 0) {
    if (!riduci.matches) el?.animate?.([
      { opacity: .35, transform: "translateY(.5vw)" },
      { opacity: 1, transform: "none", filter: "drop-shadow(0 0 .65vw #eac57c)" },
      { filter: "none" },
    ], { duration: 920, delay: ritardo, fill: "backwards" });
  }
  function scena(st, prima) {
    const { fase, indice, round, giocatori } = st;
    const tipo = round?.tipo;
    if (fase === "attesa") {
      const i = giocatori.findIndex(g => !prima?.giocatori.some(x => x.id === g.id));
      if (!prima || prima.fase !== "attesa") return ["sala"];
      if (i >= 0) {
        evidenzia(document.querySelectorAll(".tv .griglia .carta")[i]);
        return ["arrivo", giocatori[i].nome];
      }
    }
    if (fase === "presenta") {
      if (prima?.fase === "attesa" || indice === 0) {
        evidenzia(document.querySelector(".tv .titolone"));
        return ["inizio"];
      }
      if ((st.numeroRound ?? indice + 1) === st.totale) return ["ultimo"];
      if (Object.hasOwn(copione, tipo)) return [tipo];
    }
    if (tipo === "asta") {
      if (fase === "scelta") return ["asta"];
      if (fase === "gioco") return ["astaIndizi"];
      if (fase === "ultima") return ["astaRisposta"];
    }
    if (fase === "vota" || fase === "ultima") return [fase === "vota" ? "voto" : "ultima"];
    if (fase === "svela") {
      if (tipo === "momento") return [];
      if (tipo === "traditore" && round.scoperto) return ["smascherato"];
      const parole = round.scritto?.map(x => x.parola);
      if (tipo === "telepatia" && parole?.length > 1 && parole[0] && new Set(parole).size === 1) return ["uguali"];
      if (tipo === "impostore" && round.preso === false && round.votato?.some(x => x.fatto)) return ["bluff"];
      if (prima?.fase === "vota") evidenzia(document.querySelector(".tv .corpo"), 180);
      return ["svela"];
    }
    if (fase === "classifica" && giocatori.length > 1) {
      const [a, b] = [...giocatori].sort((x, y) => y.punti - x.punti);
      if (a.punti === b.punti) return a.punti ? ["pareggio"] : [];
      if (giocatori.some(g => g.punti - g.ultimiPunti > a.punti - a.ultimiPunti)) return ["rimonta", a.nome];
    }
    if (fase === "fine") {
      evidenzia(document.querySelector(".tv .podio"), 320);
      return ["fine"];
    }
    return [];
  }
  function aggiorna(st) {
    if (!barra) monta();
    // L'HTTP di riserva ripubblica l'intera stanza ogni secondo. Una sola
    // battuta per cambio scena, anche quando si aggiornano i voti in diretta.
    const presenti = st.fase === "attesa" ? st.giocatori.map(g => g.id).join(",") : "";
    const nuova = [st.codice, st.indice, st.fase, presenti].join("/");
    if (nuova === chiave) return;
    chiave = nuova;
    const [tipo, nome] = scena(st, precedente);
    precedente = st;
    clearTimeout(scadenza);
    interrompi();
    barra.dataset.scena = tipo || "";
    testo.textContent = "";
    if (!tipo) return;
    const battuta = pesca(tipo);
    testo.textContent = (nome ? nome + " · " : "") + battuta.testo;
    scadenza = setTimeout(() => { testo.textContent = ""; }, 6200);
    if (!riduci.matches) {
      barra.querySelector("p").animate?.([{opacity: 0}, {opacity: 1}], {duration: 260});
    }
    if (!muto && sbloccato && !document.hidden) {
      suona(tipo);
      if (tipo === "fine" && !riduci.matches) saluto = setTimeout(() => recita(battuta), 4200);
      else recita(battuta);
    }
  }
  window.regiaParty = { aggiorna, attiva, copione };
})();
