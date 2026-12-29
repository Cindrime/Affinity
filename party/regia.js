// Regia del tabellone. Nessun dato privato del telefono, nessun servizio vocale remoto.
(() => {
  "use strict";
  const copione = {
    sala: ["Aprite la porta alle stelle.", "Scegliete il vostro posto nel cielo.", "La notte è vostra."],
    arrivo: ["C’è una nuova stella in sala!", "Fate spazio nella costellazione.", "Un applauso di benvenuto!", "Ecco un’altra mente da decifrare."],
    inizio: ["Io sono Mira. Si va in scena!", "Luci basse, menti accese. Si parte!", "Benvenuti nella mia costellazione.", "Dichiaro aperti i giochi!"],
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
  let muto = false, sbloccato = false, sintesi = false;
  const sintetizzatore = window.speechSynthesis;
  const italiana = () => sintetizzatore?.getVoices().find(v => v.localService && /^it(-|$)/i.test(v.lang));
  let saluto, fraseSospesa = false;
  function interrompi() {
    clearTimeout(saluto);
    if (uscita) { uscita.disconnect(); uscita = null; }
    fermaVoce();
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
  // La regia mantiene le reazioni testuali in assenza di audio o WebGL.
  let palco, musica, canzone, corrente, tipoOra, turno = 0, ultimaClip = '', inizio = 0;
  let voci = true, brani = true, pausa = false, caricata = false;
  const varianti=new Map(), storia=new Map();
  const sveglia=()=>window.dispatchEvent(new Event('mira-posa'));
  function movimento(){
    return {clip:ultimaClip,t:audio && !pausa ? contesto.currentTime-inizio : -1};
  }
  function disponibile(){return corrente?.palcoAttivo!==false}
  function attivo(){return sbloccato&&!muto&&!document.hidden&&!pausa}
  function mix(){
    if(!musica && contesto && disponibile() && attivo()){
      try { musica=window.colonnaParty?.crea(contesto); } catch { /* La voce è indipendente dai brani. */ }
    }
    if(corrente)musica?.scena(corrente,brani&&disponibile()&&attivo());
  }
  function fermaVoce(){
    turno++;
    if(audio){audio.onended=null;audio.stop();audio.disconnect();audio=null}
    if(frase){sintetizzatore.cancel();frase=null}
    ultimaClip='';
    musica?.voce(false);
    sveglia();
  }
  async function recita(tipo){
    if(!voci || !attivo() || !tipo)return;
    const id=++turno;
    if(sintesi&&italiana())return parla({testo:testo.textContent});
    if(!contesto||!disponibile()||!window.battuteMira?.[tipo])return;
    const clip=tipo+(varianti.get(tipo)===1?2:1);
    varianti.set(tipo,Number(clip.at(-1)));
    try {
      const r=await fetch('/party/voci/'+clip+'.mp3');
      if(!r.ok||id!==turno)return;
      const buffer=await contesto.decodeAudioData(await r.arrayBuffer());
      if(id!==turno || !attivo())return;
      const fonte=contesto.createBufferSource();
      fonte.buffer=buffer;fonte.connect(contesto.destination);
      audio=fonte;ultimaClip=clip;
      musica?.voce(true);
      inizio=contesto.currentTime+.055;
      fonte.onended=()=>{
        fonte.disconnect();
        if(audio!==fonte)return;
        audio=null;ultimaClip='';musica?.voce(false);sveglia();
      };
      fonte.start(inizio);sveglia();
    } catch { /* Resta il testo se manca la registrazione. */ }
  }
  function attiva(){
    if(!barra)return;
    const prima=!sbloccato;
    sbloccato=true;
    try{
      const AC=window.AudioContext||window.webkitAudioContext;
      if(AC)contesto ||= new AC();
      if(contesto?.state==='suspended')contesto.resume().catch(()=>{});
    }catch{}
    aggiornaTasti();mix();
    if(prima&&tipoOra&&corrente.fase==='attesa'&&!pausa)annuncia(tipoOra);
  }
  function aggiornaTasti(){
    suono.textContent=muto||!sbloccato?'Attiva audio':'Silenzia';
    voce.hidden=!disponibile()&&!italiana();
    voce.textContent=!voci?'Voce off':sintesi?'Locale':'Mira';
    voce.title='Voce di Mira, voce locale se disponibile o solo sottotitoli';
    voce.setAttribute('aria-pressed',String(voci));
    canzone.hidden=!disponibile();
    canzone.textContent=brani?'Musica ✓':'Musica';
    canzone.setAttribute('aria-pressed',String(brani));
  }
  function sospendi(v){
    if (pausa===v) return;
    pausa=v;
    if (v) {
      musica?.arresta();
      fraseSospesa=!!audio;
      if (audio) contesto.suspend().catch(()=>{});
      else interrompi();
    } else {
      contesto?.resume().catch(()=>{});
      mix();
      if(fraseSospesa&&audio) sveglia();
      else if(tipoOra&&attivo()) annuncia(tipoOra);
      fraseSospesa=false;
    }
  }
  function monta(){
    barra=document.createElement('aside');
    barra.id='regia';
    barra.setAttribute('aria-label','Regia TV');
    barra.innerHTML='<div><button type="button"></button><button type="button"></button><button type="button"></button></div><p role="status"><b>Mira</b> <span></span></p>';
    document.body.append(barra);
    [suono,voce,canzone]=barra.querySelectorAll('button');
    testo=barra.querySelector('span');
    palco=document.createElement('div');palco.id='mira-palco';palco.setAttribute('aria-hidden','true');
    palco.hidden=true;document.body.append(palco);
    for(const ev of ['pointerdown','keydown'])barra.addEventListener(ev,e=>e.stopPropagation());
    suono.onclick=()=>{
      muto=sbloccato&&!muto;
      if(muto){interrompi();mix();aggiornaTasti()}
      else attiva();
    };
    voce.onclick=()=>{
      fermaVoce();
      if(voci&&!sintesi&&italiana())sintesi=true;
      else {voci=!voci;sintesi=false}
      if(voci)muto=false;
      const prima=sbloccato;attiva();
      if(voci&&prima&&tipoOra&&testo.textContent)annuncia(tipoOra);
    };
    canzone.onclick=()=>{brani=!brani;if(brani)muto=false;attiva()};
    sintetizzatore?.addEventListener?.('voiceschanged',aggiornaTasti);
    document.addEventListener('visibilitychange',()=>{
      if(document.hidden){interrompi();musica?.arresta()}else mix();
    });
    window.addEventListener('pagehide',()=>{interrompi();musica?.arresta()});
    aggiornaTasti();
  }
  function inquadra(st){
    const grande=st.fase==='presenta'||(st.fase==='fine'&&document.querySelector('.finale .podio:not(.esteso)'));
    palco.hidden=!disponibile();
    palco.dataset.piano=grande?'scena':'bordo';
    document.body.classList.toggle('con-mira',disponibile());
    document.body.classList.toggle('proscenio',disponibile()&&!!grande);
    if(!caricata && disponibile() && !riduci.matches && !navigator.connection?.saveData){
      caricata=true;
      const lib=document.createElement('script');
      lib.src='/party/palco/interprete.js';
      document.head.append(lib);
    }
    sveglia();
  }
  function annuncia(tipo){
    if(!tipo)return;
    const conVoce=voci&&disponibile()&&!sintesi&&window.battuteMira?.[tipo];
    // Lascia spazio alle conversazioni e non ripete la stessa incisione a ogni svelamento.
    const frequente=['arrivo','voto','svela','rimonta','asta','pareggio'].includes(tipo);
    const silenziosa=frequente&&performance.now()-(storia.get(tipo)??-Infinity)<(tipo==='arrivo'?12000:46000);
    testo.textContent=conVoce&&!silenziosa?window.battuteMira[tipo]:pesca(tipo).testo;
    clearTimeout(scadenza);
    scadenza=setTimeout(()=>{testo.textContent=''},tipo==='fine'?8100:5700);
    if(!attivo())return;
    suona(tipo);
    if(silenziosa&&!sintesi)return;
    storia.set(tipo,performance.now());
    if(tipo==='fine'&&!riduci.matches)saluto=setTimeout(()=>recita(tipo),3800);
    else recita(tipo);
  }
  let precedente, chiave;
  const riduci = matchMedia("(prefers-reduced-motion: reduce)");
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
      if (tipo === "impostore" && !round.senzaVerdetto && round.preso === false && round.votato?.some(x => x.fatto)) return ["bluff"];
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
    corrente=st;
    if (!barra) monta();
    const epilogo=st.fase==='fine' && !!document.querySelector('.epilogo');
    // L'HTTP di riserva ripubblica l'intera stanza ogni secondo. Una sola
    // battuta per cambio scena, anche quando si aggiornano i voti in diretta.
    const presenti = st.fase === "attesa" ? st.giocatori.map(g => g.id).join(",") : "";
    const nuova = [st.codice, st.indice, st.fase, presenti].join("/");
    if (nuova === chiave) {
      if(st.fase==='fine' && epilogo===document.body.classList.contains('proscenio'))inquadra(st);
      return;
    }
    chiave = nuova;
    inquadra(st);
    const [tipo, nome] = scena(st, precedente);
    precedente = st;
    clearTimeout(scadenza);
    interrompi();
    barra.dataset.scena = tipo || "";
    testo.textContent = "";
    tipoOra=tipo;mix();aggiornaTasti();
    if (!tipo) return;
    annuncia(tipo);
    if(nome)testo.textContent=nome+' · '+testo.textContent;
  }
  function azzera(){
    chiave=null;precedente=null;storia.clear();interrompi();clearTimeout(scadenza);
  }
  window.regiaParty={aggiorna,attiva,copione,movimento,sospendi,azzera,
    volata(v){musica?.volata(v)}};
})();
