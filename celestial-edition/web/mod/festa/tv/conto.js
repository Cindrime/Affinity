// Il tempo viene dal server tramite l'orologio esistente. Nessun timer parallelo.
(() => {
  const attive = new Set(["gioco", "vota", "ultima", "scelta"]);
  function tick(el, secondi) {
    const acceso = secondi >= 0 && secondi <= 5 && attive.has(el.dataset.fase);
    const passo = acceso ? String(secondi) : "";
    if ((el.dataset.passo || "") === passo) return;
    el.classList.toggle("conto", acceso);
    el.parentElement.classList.toggle("in-volata", acceso);
    if (acceso) {
      el.dataset.passo = passo;
      el.style.setProperty("--residuo", secondi * 20 + "%");
    } else {
      delete el.dataset.passo;
      el.style.removeProperty("--residuo");
    }
  }
  window.contoParty = { tick };
})();
