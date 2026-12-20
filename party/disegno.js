(() => {
  "use strict";
  const colori = ["#ffdf9a", "#71e1f4", "#ff9acd"];
  const nomi = ["Oro", "Cielo", "Rosa"];

  // Il tracciato SVG contiene esclusivamente numeri decodificati dal foglio.
  function linea(t) {
    const punti = [];
    for (let i = 1; i < t.length; i += 4) {
      punti.push(parseInt(t.slice(i, i + 2), 16), parseInt(t.slice(i + 2, i + 4), 16));
    }
    return `<path stroke="${colori[+t[0]]}" d="M${punti.join(" ")} l0 0"/>`;
  }
  function foglio(tratti, lato, attivo = false) {
    return `<svg viewBox="0 0 256 256" id="foglio" class="pan" fill="none" stroke-width="2.6"
      stroke-linecap="round" stroke-linejoin="round" aria-label="Foglio da disegno"
      style="background:radial-gradient(circle at 50% 25%,#241f50,#0c1027);width:${lato};aspect-ratio:1;align-self:center;flex:none;${attivo ? "touch-action:none;cursor:crosshair" : ""}">
      ${tratti.map(linea).join("")}</svg>`;
  }
  function tv(st, esc) {
    const r = st.round;
    const nomiGiusti = st.giocatori.filter(g => r.indovinato.includes(g.id)).map(g => esc(g.nome));
    return `<div class="corpo" style="align-items:center;justify-content:center;text-align:center">
      ${foglio(r.tratti, "min(39vw,72vh)")}
      <div style="width:44vw;overflow-wrap:anywhere">
        <div class="tag">Al pennello · ${esc(r.nome)}</div>
        <div class="s" style="font-size:4vw;margin:1.6vw 0">${st.fase === "svela" ? esc(r.parola) : "Cosa vedi?"}</div>
        <div class="smo">${st.fase === "svela" ? "Hanno indovinato" : "Scrivi la risposta sul telefono"}</div>
        <div class="cia" style="line-height:1.6;margin-top:1vw">${nomiGiusti.map(n => "✓ " + n).join("　") || (st.fase === "svela" ? "Nessuno stavolta" : "")}</div>
      </div></div>`;
  }
  function tel(st, me, esc) {
    const r = st.round;
    if (st.fase === "svela") return `<div class="pan" style="padding:14px">La parola era <b class="oro">${esc(r.parola)}</b></div>`;
    if (me.id === r.artista) return `
      <div class="s" style="font-size:26px">Disegna <span class="cia">${esc(r.parola)}</span></div>
      <div class="smo" style="font-size:14px">Niente lettere. Solleva il dito per mostrare il tratto.</div>
      ${foglio([], "min(100%,48vh)", true)}
      <div style="display:flex;align-items:center;justify-content:center;flex-wrap:wrap">
        ${colori.map((c, i) => `<button aria-label="${nomi[i]}" class="chip" data-colore="${i}" style="color:${c};width:44px;height:44px">●</button>`).join("")}
        <button id="annullaTratto" class="chip" style="height:44px">Annulla</button>
      </div>
      <div class="smo" id="statoFoglio" role="status" style="text-align:center;font-size:14px"></div>`;
    return `<div class="s" style="font-size:25px">${esc(r.nome)} disegna</div>
      ${foglio([], "min(100%,32vh)")}
      ${r.indovinato.includes(me.id) ? '<div class="cia">Hai indovinato! Tieni il segreto.</div>' :
        `<input class="campo" id="testo" aria-label="La tua risposta" placeholder="Cosa vedi?" maxlength="60" autocomplete="off" enterkeyhint="send">
        <button class="btn" data-az="manda">Manda</button>
        <div class="smo" style="overflow-wrap:anywhere">${r.provate.length ? "Hai già provato " + r.provate.map(esc).join(" · ") : ""}</div>`}`;
  }

  // Una coda per foglio. I riscontri WebSocket possono arrivare sia come
  // stato sia come esito. La revisione impedisce tratti doppi o fuori ordine.
  let sessione;
  function monta(st, me, invia) {
    const r = st.round;
    if (r?.tipo !== "disegno" || st.fase !== "gioco" || me?.id !== r.artista) {
      sessione?.stop.abort();
      sessione = null;
      // Aggiorna solo il disegno per chi scrive, senza sostituire la tastiera.
      if (r?.tipo === "disegno" && st.fase === "gioco") {
        document.getElementById("foglio").innerHTML = r.tratti.map(linea).join("");
      }
      return;
    }
    if (sessione?.scadenza !== st.scadenza) {
      sessione?.stop.abort();
      sessione = crea(st.scadenza, invia);
    }
    sessione.aggiorna(r);
  }

  function crea(scadenza, invia) {
    const stop = new AbortController();
    const coda = [];
    let base = [], rev = -1, inviando = false, svg, colore = 0, errore = "", dito = null, bozza = "";
    function mostra() {
      if (stop.signal.aborted) return;
      const tratti = base.slice();
      for (const x of coda) x === "-" ? tratti.pop() : tratti.push(x);
      svg.innerHTML = tratti.map(linea).join("") + "<g>" + (bozza ? linea(bozza) : "") + "</g>";
      document.getElementById("annullaTratto").disabled = !tratti.length || dito !== null;
      document.querySelectorAll("[data-colore]").forEach(b => {
        const scelto = +b.dataset.colore === colore;
        b.setAttribute("aria-pressed", String(scelto));
        b.style.outline = scelto ? "2px solid currentColor" : "";
      });
      document.getElementById("statoFoglio").textContent = errore || (coda.length ? "Invio…" : "Foglio sincronizzato");
    }
    function ricevi(r) {
      if (r.revisione <= rev) return;
      if (rev >= 0) coda.splice(0, r.revisione - rev);
      rev = r.revisione;
      base = r.tratti;
    }
    async function inviaCoda() {
      if (inviando || stop.signal.aborted || !coda.length) return;
      inviando = true;
      const n = rev;
      const esito = await invia({ t: "scelta", scelta: scadenza + "/" + n + "/" + coda[0] })
        .catch(() => ({ errore: "Connessione persa. Riprova." }));
      if (stop.signal.aborted) return;
      if (esito.stato?.scadenza === scadenza) ricevi(esito.stato.round);
      if (rev === n) {
        errore = esito.errore || "Foglio non sincronizzato. Riprova.";
        coda.length = 0;
      }
      inviando = false;
      mostra();
      inviaCoda();
    }
    function punto(e) {
      const area = svg.getBoundingClientRect();
      const coord = v => Math.max(0, Math.min(255, Math.round(v * 255))).toString(16).padStart(2, "0");
      const xy = coord((e.clientX - area.left) / area.width) + coord((e.clientY - area.top) / area.height);
      if (bozza.length > 1 && xy === bozza.slice(-4)) return;
      if (bozza.length >= 673) {
        // Dirada i punti già acquisiti per poter continuare anche un gesto lungo.
        bozza = bozza[0] + bozza.slice(1).replace(/(....)..../g, "$1");
      }
      bozza += xy;
      // Solo l'ultimo tratto cambia durante il gesto, anche su un foglio pieno.
      svg.lastElementChild.innerHTML = linea(bozza);
      document.getElementById("annullaTratto").disabled = true;
    }
    function aggiungi(t) {
      if (coda.length >= 32) {
        errore = "Invio lento. Attendi prima di disegnare ancora.";
        mostra();
        return;
      }
      coda.push(t);
      errore = "";
      mostra();
      inviaCoda();
    }
    // Segui il dito anche se la testa della pagina viene ridisegnata dal server.
    window.addEventListener("pointermove", e => { if (dito === e.pointerId) punto(e); }, { signal: stop.signal });
    function termina(e) {
      if (e.pointerId !== dito) return;
      const t = bozza;
      dito = null;
      bozza = "";
      aggiungi(t);
    }
    for (const tipo of ["pointerup", "pointercancel"]) window.addEventListener(tipo, termina, { signal: stop.signal });
    function aggiorna(r) {
      ricevi(r);
      svg = document.getElementById("foglio");
      svg.onpointerdown = e => {
        if (dito !== null || e.button !== 0) return;
        dito = e.pointerId;
        bozza = String(colore);
        punto(e);
      };
      document.querySelectorAll("[data-colore]").forEach(b => {
        b.onclick = () => { colore = +b.dataset.colore; mostra(); };
      });
      document.getElementById("annullaTratto").onclick = () => aggiungi("-");
      mostra();
    }
    return { stop, scadenza, aggiorna };
  }
  window.disegnoParty = { tv, tel, monta };
})();
