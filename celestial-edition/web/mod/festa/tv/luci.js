// Luci indipendenti dai ridisegni del tabellone e dai messaggi periodici.
(() => {
  "use strict";
  const riduci = matchMedia("(prefers-reduced-motion: reduce)");
  const colori = ["#ffdd83", "#61f7ef", "#ff8fcf", "#fff1bd"];
  let palco, sessione, fase, presenti = new Set(), timer, frame, tela;

  function spegni() {
    clearTimeout(timer);
    cancelAnimationFrame(frame);
    tela?.remove();
    tela = null;
  }

  // Una sola superficie, al massimo 1152 px anche su un televisore 4K.
  // Le due batterie laterali lasciano libero il centro per il podio.
  function festeggia() {
    if (riduci.matches || document.hidden || !palco.isConnected) return;
    tela = document.createElement("canvas");
    tela.width = Math.min(innerWidth, 1152);
    tela.height = Math.min(innerHeight, 720, Math.round(tela.width * innerHeight / innerWidth));
    const c = tela.getContext("2d");
    if (!c) return;
    palco.append(tela);
    c.scale(tela.width / 1152, tela.height / 648);
    const scintille = [], nastri = [];
    for (const lato of [-1, 1]) {
      for (let k = 0; k < 3; k++) {
        const x = 576 + lato * [395, 485, 342][k], y = [171, 288, 119][k];
        for (let i = 0; i < 32; i++) {
          const angolo = i * Math.PI / 16;
          const r = i % 2 ? 72 : 116;
          scintille.push({
            x, y, dx: Math.cos(angolo) * r, dy: Math.sin(angolo) * r,
            inizio: k * .78 + (lato === 1 ? .29 : 0), colore: colori[(k + (lato === 1 ? 1 : 0)) % 4],
          });
        }
      }
      for (let i = 0; i < 54; i++) nastri.push({
        x: 576 + lato * (512 - Math.random() * 265),
        y: -25 - Math.random() * 340, velocita: 114 + Math.random() * 67,
        svolta: Math.random() * 6.28, colore: colori[i % 4],
      });
    }
    const via = performance.now();
    let ultimo = -50;
    function disegna(ora) {
      const t = (ora - via) / 1000;
      if (t >= 6.8 || document.hidden) return spegni();
      frame = requestAnimationFrame(disegna);
      if (ora - ultimo < 32) return;
      ultimo = ora;
      c.clearRect(0, 0, 1152, 648);
      for (const p of scintille) {
        const eta = (t - p.inizio) / 1.42;
        if (eta < 0 || eta >= 1) continue;
        const r = 1 - (1 - eta) ** 3;
        const x = p.x + p.dx * r, y = p.y + p.dy * r + 62 * eta * eta;
        c.fillStyle = p.colore;
        c.globalAlpha = 1 - eta;
        c.fillRect(x - 1, y - 4, 2, 9);
        c.fillRect(x - 4, y - 1, 8, 2);
        c.globalAlpha *= .4;
        c.fillRect(x - p.dx * .08, y - p.dy * .08 - 6 * eta, 2, 2);
      }
      c.globalAlpha = Math.min(1, 6.8 - t);
      for (const p of nastri) {
        const y = p.y + p.velocita * t;
        if (y < -8 || y > 640) continue;
        c.save();
        c.translate(p.x + Math.sin(t * 3 + p.svolta) * 32, y);
        c.rotate(p.svolta + t * 3);
        c.fillStyle = p.colore;
        c.fillRect(-2, -5, 4 * Math.cos(t * 6 + p.svolta), 10);
        c.restore();
      }
    }
    frame = requestAnimationFrame(disegna);
  }

  function aggiorna(st) {
    if (!palco) {
      palco = document.createElement("div");
      palco.id = "luci-party";
      palco.setAttribute("aria-hidden", "true");
      palco.innerHTML = "<i></i>".repeat(4);
      document.body.append(palco);
    }
    const sala = st.fase === "attesa", finale = st.fase === "fine";
    if (sessione !== st.codice || fase !== st.fase) {
      spegni();
      if (finale && !riduci.matches) timer = setTimeout(festeggia, 3000);
      presenti.clear();
      sessione = st.codice;
      fase = palco.dataset.fase = st.fase;
      palco.hidden = !sala && !finale;
    }
    if (finale && document.querySelector(".tv .epilogo")) spegni();
    if (!sala) return;
    const carte = document.querySelectorAll(".tv .griglia .carta");
    st.giocatori.forEach(({ id }, i) => {
      if (!presenti.has(id) && !riduci.matches) carte[i]?.classList.add("benvenuto-party");
    });
    presenti = new Set(st.giocatori.map(g => g.id));
  }
  riduci.addEventListener?.("change", spegni);
  document.addEventListener("visibilitychange", () => { if (document.hidden) spegni(); });
  window.luciParty = { aggiorna };
})();
