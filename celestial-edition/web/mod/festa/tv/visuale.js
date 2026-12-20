// Viste del gioco Party, derivate per l’anteprima locale. La regia e tutti i giocatori restano in questo browser.
const G = "../../../art/";
const AVATAR = ["bardo", "astronoma", "drago", "bibliotecaria", "detective", "alchimista", "cartografo", "cavaliere_lunare", "fenice",
  "gatta_astronauta", "giardiniera_lunare", "gufo", "lupo_argento", "maga_stelle", "monaco", "oracolo", "pilota", "pirata_cielo", "robot", "sirena", "viaggiatrice", "volpe"];
const SFONDI = { asta:"arena", chi_di_noi:"ruota_astrale", processo:"castello", mimo:"arena", intesa:"osservatorio", storia:"lanterne", non_ridere:"anfiteatro", disegno:"osservatorio", traditore:"carte", attesa: "lanterne", indovina: "osservatorio", telepatia: "ruota_astrale", impostore: "carte", scrivi_vota: "castello", momento: "arena", classifica: "anfiteatro", fine: "anfiteatro" };
const LOGO = G + "marchio/a_allusive.png";
const $app = document.getElementById("app");
const esc = (x) => String(x ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const imgAv = (a) => a && AVATAR.includes(a) ? G + "avatar/avatar_" + a + ".webp" : G + "arte/avatar.webp";
const pct = (x) => x == null ? "–" : (x >= 100 ? "100%" : (Math.round(x * 10) / 10).toString().replace(".", ",") + "%");
const sfondo = (nome) => { document.getElementById("sfondo").style.backgroundImage = "url(" + G + "arte/" + nome + ".webp)"; };
const leggi = (k) => { try { return JSON.parse(sessionStorage.getItem("ce-festa-"+k) || "null"); } catch { return null; } };
const scrivi = (k, v) => { try { sessionStorage.setItem("ce-festa-"+k, JSON.stringify(v)); } catch {} };

// ------------------------------------------------------------ tempo che resta (si aggiorna da solo)
let colleg = null;
const ruoloVisto = new Set(); // round in cui il telefono mostra il ruolo segreto
setInterval(() => {
  for (const el of document.querySelectorAll("[data-scade]")) {
    const s = Math.max(0, Math.ceil((+el.dataset.scade - (colleg ? colleg.ora() : Date.now())) / 1000));
    el.textContent = Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    window.contoParty.tick(el, s);
  }
}, 250);
const orologio = (st) => st.scadenza ? '<span class="orologio" data-fase="' + st.fase + '" data-scade="' + st.scadenza + '"></span>' : "";

// ridisegna senza perdere quello che si sta scrivendo
let ultimoHtml = "";
function disegna(html) {
  // stesso disegno di prima (il giro HTTP manda lo stato ogni secondo): non si tocca niente, così le animazioni non ripartono
  if (html === ultimoHtml) return;
  ultimoHtml = html;
  const a = document.activeElement, id = a && a.id, val = a && a.value, sel = a && a.selectionStart;
  const valori = {}; for (const el of $app.querySelectorAll("input[id]")) valori[el.id] = el.value;
  $app.innerHTML = html;
  for (const [k, v] of Object.entries(valori)) { const el = document.getElementById(k); if (el && !el.value) el.value = v; }
  if (id) { const el = document.getElementById(id); if (el) { el.focus(); if (val != null && el.value === val && sel != null) try { el.setSelectionRange(sel, sel); } catch {} } }
}

const nomeDi = (st, id) => st.giocatori.find((g) => g.id === id)?.nome ?? "?";
const avDi = (st, id) => st.giocatori.find((g) => g.id === id)?.avatar;
// Il fallback serve anche durante un aggiornamento a serata iniziata.
const ordinati = st => [...st.giocatori].sort((a, b) => b.punti - a.punti)
  .map((g, _, tutti) => ({...g, posto: g.posto ?? 1 + tutti.filter(x => x.punti > g.punti).length}));
const condiviso = (o, g) => o.some(x => x.id !== g.id && x.posto === g.posto);
const medaglia=i=>(i+1)+"°";
function tipoSfondo(st) {
  if (st.fase === "attesa") return "attesa";
  if (st.fase === "classifica" || st.fase === "fine") return st.fase;
  return st.round?.tipo || "attesa";
}

// ------------------------------------------------------------ TV
function catalogo(st) {
  const x = st.serate.find(v => v.id === st.serata.id);
  return `<label class="tag" for="catalogo">${st.serata.round.length} round · ${esc(x.durata)}</label>
    <select id="catalogo" class="campo">${st.serate.map(v =>
      `<option value="${esc(v.id)}" ${v.id === x.id ? "selected" : ""}>${esc(v.nome)}</option>`).join("")}</select>
    <div class="smo">${esc(x.descrizione)}</div>
    <div>${st.opzioni.map(o => `<button class="chip ${o.acceso ? "su" : ""}" aria-pressed="${o.acceso}" data-az="opzione" data-id="${esc(o.id)}" data-acceso="${o.acceso ? 0 : 1}">${esc(o.nome)} ${o.acceso ? "✓" : "✗"}</button>`).join("")}</div>`;
}
document.addEventListener("change", e => {
  if (e.target.id === "catalogo") colleg.manda({ t: "serata", id: e.target.value });
});
let paginaFinale = 0, ultimaTv, timerFinale;
function carteFinali(st) {
  return `<div class="carte-finali">${st.missioni.map(m =>
    `<div class="pan"><b class="oro">${esc(m.nome)}${m.traditore ? " · Traditore" : ""}</b>
     <span class="cia">${m.fatta ? "Riuscita" : "Incompiuta"}</span><div>${esc(m.testo)}</div></div>`).join("")}</div>`;
}
function votoTraditore(st, me) {
  const r = st.round;
  if (r.tipo !== "traditore") return "";
  const chi = esc(nomeDi(st, r.traditore));
  if (me && r.conta) return `<p>Il traditore era ${chi}.</p>`;
  if (me) return `<div class="s grande">Chi ha cercato di farvi cambiare idea?</div>${st.giocatori.filter(g => g.id !== me.id).map(g =>
    `<button class="pan scelta ${r.mioVoto === g.id ? "su" : ""}" data-az="voto" data-id="${esc(g.id)}">${esc(g.nome)} ${r.mioVoto === g.id ? "✓" : ""}</button>`).join("")}`;
  return `<div class="corpo verdetto"><div class="tag">Il traditore</div><div class="s">${r.conta ?
    chi + (r.scoperto ? " è stato scoperto!" : " ha evitato il verdetto!") : "Chi ha cercato di farvi cambiare idea?"}</div>
    ${r.conta ? st.giocatori.map(g => `<span>${esc(g.nome)} · ${r.conta[g.id] || 0}</span>`).join("") : r.numero + " voti raccolti"}</div>`;
}

// Una sola targa per titolo sulla TV. Sul telefono restano le parole
// e le statistiche individuali di ciascun vincitore.
function premiSala(st) {
  const gruppi = new Map();
  for (const t of st.titoli || []) {
    if (!gruppi.has(t.nome)) gruppi.set(t.nome, []);
    gruppi.get(t.nome).push(t);
  }
  return [...gruppi.values()].map(voci => voci.length === 1 ? voci[0] : {
    nome: voci[0].nome + " · a pari merito",
    testo: voci.map(t => nomeDi(st,t.id)).join(" · "),
  });
}

function palco(st) {
  const o = ordinati(st);
  const primi = o.filter(g => g.posto === 1);
  const posti = o.filter(g => g.posto <= 3);
  const titolo = primi.length > 1 ? "Parità al primo posto!" : primi.length ? "Vince " + primi[0].nome + "!" : "Fine serata";
  // Un primo da solo sale al centro. Con più di tre medagliati, due file
  // compatte permettono di leggere anche l'ultimo nome a pari merito.
  if (primi.length === 1 && posti.length > 1 && posti.length <= 3) [posti[0],posti[1]] = [posti[1],posti[0]];
  const premi = premiSala(st);
  return `<div class="corpo finale">
    <div class="tag">${esc(st.serata.nome)} · ${st.durataMinuti} ${st.durataMinuti === 1 ? "minuto" : "minuti"}</div>
    <div class="invito-premio"><div class="s attesa-premio" aria-hidden="true">${primi.length > 1 ? "Il verdetto…" : "E vince…"}</div>
      <h1 class="s ${titolo.length > 19 ? "lungo" : ""}">${esc(titolo)}</h1></div>
    <div class="podio${posti.length > 3 ? " esteso" : ""}">${posti.map(g =>
      `<div class="posto posto-${g.posto}" style="--ritardo:${[3,1.35,.2][g.posto-1]}s">
        <div class="ritratto"><img src="${imgAv(g.avatar)}" alt=""><span class="rango">${g.posto}</span></div>
        <div class="gradino"><div class="nome ${g.nome.length>10 ? "lungo" : ""}">${esc(g.nome)}</div>
          <div class="punti"><span>${g.punti}</span> <small>punti</small></div></div></div>`).join("")}</div>
    <div class="onorificenze">
      ${premi.map((t,i) => `<div class="premio" ${i ? "hidden" : ""}><b class="s">${esc(t.nome)}</b>${esc(t.testo)}</div>`).join("") || "Grazie per aver giocato!"}
      ${premi.length>1 ? `<button type="button" aria-label="Premio successivo">1 / ${premi.length} ›</button>` : ""}
    </div></div>`;
}

// Il polling può richiamare la vista ogni secondo. La cerimonia parte una volta sola.
let ultimoPalco, giroPremi;
function animaPalco(debutto) {
  const palco = $app.querySelector(".finale");
  if (palco === ultimoPalco) return;
  ultimoPalco = palco;
  clearInterval(giroPremi);
  if (!palco) return;
  const moto = !matchMedia("(prefers-reduced-motion: reduce)").matches;
  if (debutto && moto) {
    palco.classList.add("debutto");
    const inizio = performance.now();
    const contatori = [...palco.querySelectorAll(".posto")].map(el => {
      const nodo = el.querySelector(".punti span");
      return { nodo, valore:Number(nodo.textContent), ritardo:parseFloat(el.style.getPropertyValue("--ritardo"))*1000 };
    });
    function conta(ora) {
      if (!palco.isConnected) return;
      for (const {nodo,valore,ritardo} of contatori) {
        const f = Math.max(0, Math.min(1,(ora-inizio-ritardo)/850));
        nodo.textContent = Math.round(valore*(1-(1-f)**3));
      }
      if (ora-inizio<3900) requestAnimationFrame(conta);
    }
    requestAnimationFrame(conta);
  }
  const voci = palco.querySelectorAll(".premio"), avanti = palco.querySelector("button");
  if (!avanti) return;
  let indice = 0;
  function prossimo() {
    voci[indice].hidden = true;
    indice = (indice+1)%voci.length;
    voci[indice].hidden = false;
    avanti.textContent = (indice+1)+" / "+voci.length+" ›";
  }
  avanti.onclick = () => { clearInterval(giroPremi); clearTimeout(timerFinale); prossimo(); };
  if (moto) {
    let attesa = debutto;
    giroPremi = setInterval(() => {
      if (!attesa) prossimo();
      attesa = false;
    }, 4200);
  }
}

function disegnaTv(st) {
  const debutto = st.fase === "fine" && ultimaTv?.fase !== "fine";
  if (st.missioni && st.fase === "fine" && ultimaTv?.fase !== "fine") {
    timerFinale = setTimeout(() => {
      paginaFinale = 1;
      disegnaTv(ultimaTv);
    }, Math.max(14000, 4500 + premiSala(st).length * 4200));
  }
  if (st.fase !== "fine") clearTimeout(timerFinale);
  ultimaTv = st;
  if (st.fase !== "fine") paginaFinale = 0;
  sfondo(SFONDI[tipoSfondo(st)] || "lanterne");
  
  const testa = (sopra) => `<div class="testa"><img class="logo" src="${LOGO}" alt=""><div class="s" style="font-size:2.3vw">Allusive Party</div>
    <div style="flex:1"></div><div class="tag">${sopra || ""}</div><div style="width:1.6vw"></div>${orologio(st)}</div>`;
  const comandi = `<div class="comandi">
    ${st.fase === "fine" ? `${st.missioni ? '<button class="btn chiaro" data-az="pagina">' + (paginaFinale ? "Podio" : "Missioni") + '</button>' : ""}<button class="btn" data-az="rivincita">Rivincita</button><button class="btn chiaro" data-az="nuova">Nuova serata</button>`
      : st.fase === "attesa" ? `<button class="btn" data-az="avvia" ${st.giocatori.length < 2 || window.astaParty.occorrono(st) ? "disabled" : ""}>Inizia</button>` : window.astaParty.attiva(st) ? "" : `<button class="btn chiaro" data-az="avanti">Avanti</button>`}
    </div>`;
  let corpo = "";
  const R = st.round;
  if (st.fase === "attesa") {
    corpo = sala(st);
  } else if (st.fase === "presenta") {
    corpo = `<div class="corpo" style="flex-direction:column;align-items:center;justify-content:center;text-align:center">
      <div class="tag entra">Round ${(st.numeroRound ?? st.indice + 1)} di ${st.totale}</div>
      <div class="s titolone entra">${esc(R.titolo)}</div>
      <div class="pan entra" style="padding:1.4vw 2vw;max-width:62vw;font-size:2vw;line-height:1.4;margin-top:1.4vw">${esc(R.testo)}</div></div>`;
  } else if (st.fase === "classifica") {
    corpo = `<div class="corpo" style="flex-direction:column"><div class="s" style="font-size:4vw">Classifica</div>
      <div style="display:flex;flex-direction:column;gap:.8vw;margin-top:1vw;max-width:70vw">${ordinati(st).map((g, i) => `<div class="pan carta entra" style="animation-delay:${i * 80}ms">
        <div class="s oro" style="font-size:2.4vw;width:4vw">${medaglia(g.posto - 1)}</div><img class="av" src="${imgAv(g.avatar)}" alt="">
        <div style="flex:1;font-size:1.9vw;font-weight:700">${esc(g.nome)}</div>
        <div class="cia" style="font-size:1.6vw;margin-right:1.4vw">${g.ultimiPunti ? "+" + g.ultimiPunti : ""}</div>
        <div class="s oro" style="font-size:2.4vw">${g.punti}</div></div>`).join("")}</div>
      <div class="smo" style="margin-top:1vw">${(st.numeroRound ?? st.indice + 1) < st.totale ? "Prossimo round tra poco…" : "Ultimo round finito: il podio!"}</div></div>`;
  } else if (st.fase === "fine") {
    corpo = st.squadreAsta ? window.astaParty.vista(st, null, esc) : palco(st);
  } else {
    corpo = tvRound(st);
  }
  if (paginaFinale && st.missioni) corpo = `<div class="corpo epilogo"><div class="s">Le missioni segrete</div>${carteFinali(st)}</div>`;
  disegna(`<div class="tv fase-${st.fase} tipo-${R?.tipo || "sala"}">${testa(st.fase === "attesa" ? "Serata " + st.codice : st.round ? "Round " + (st.numeroRound ?? st.indice + 1) + " di " + st.totale + " · " + esc(st.round.titolo) : "")}${corpo}${comandi}</div>`);
  animaPalco(debutto);
  window.luciParty.aggiorna(st);
  window.regiaParty.aggiorna(st); sistemaVoci(st);
}

function tvRound(st) {
  if (st.round.tipo === "asta") return window.astaParty.vista(st, null, esc);
  if (st.round.tipo === "disegno") return window.disegnoParty.tv(st, esc);
  const extra = votoTraditore(st) || window.attivitaParty.tv(st, esc);
  if (extra) return extra;
  const R = st.round, svela = st.fase === "svela";
  const punti = (id) => { const g = st.giocatori.find((x) => x.id === id); return g && g.ultimiPunti ? `<span class="cia">+${g.ultimiPunti}</span>` : ""; };
  const spuntati = (lista, campo = "fatto") => `<div class="griglia" style="grid-template-columns:repeat(5,1fr)">${lista.map((x) => `<div class="pan carta" style="flex-direction:column;text-align:center;gap:.4vw">
    <img class="av" src="${imgAv(avDi(st, x.id))}" alt=""><div style="font-weight:700">${esc(nomeDi(st, x.id))}</div><div class="${x[campo] ? "cia" : "smo pulsa"}">${x[campo] ? "✓ fatto" : "sta scrivendo…"}</div></div>`).join("")}</div>`;
  if (R.tipo === "indovina") {
    if (svela) {
      const ultimi = new Map(st.giocatori.map(g => [g.id, g.ultimiPunti]));
      const v = [...R.vicinanza].sort((a,b) => ultimi.get(b.id) - ultimi.get(a.id));
      const premio = x => ultimi.get(x.id) ? medaglia(v.filter(y => ultimi.get(y.id) > ultimi.get(x.id)).length) : "–";
      return `<div class="corpo" style="flex-direction:column"><div class="tag">La parola era</div><div class="s oro titolone entra">${esc(R.soluzione).toUpperCase()}</div>
        <div class="pan" style="padding:1.4vw 2vw;margin-top:1vw;font-size:1.9vw;line-height:1.7">${v.map(x => `<div>${premio(x)} <b>${esc(nomeDi(st, x.id))}</b> · ${x.trovata ? '<span class="cia">trovata!</span>' : x.parola ? "«" + esc(x.parola) + "» · " + pct(x.pct) : "nessuna parola"} ${punti(x.id)}</div>`).join("")}</div></div>`;
    }
    const v = [...R.vicinanza].sort((a, b) => (b.trovata - a.trovata) || ((b.pct ?? -1) - (a.pct ?? -1)));
    return `<div class="corpo"><div style="flex:1"><div class="s" style="font-size:3vw">Trova la parola segreta</div>
      <div class="pan indizi" style="margin-top:1.2vw">${R.indizi.map((x, i) => `<div class="entra">${i + 1}. ${esc(x)}</div>`).join("")}</div>
      <div class="smo" style="margin-top:1.2vw"> Scrivete dal telefono. Le parole restano <b class="oro">segrete</b>: qui si vede solo quanto siete vicini.</div></div>
      <div style="width:30vw;display:flex;flex-direction:column;gap:.8vw"><div class="tag">Chi è più vicino</div>${v.map((x) => `<div class="pan carta">
        <img class="av" style="width:3.4vw;height:3.4vw" src="${imgAv(avDi(st, x.id))}" alt=""><div style="flex:1"><div style="font-weight:700">${esc(nomeDi(st, x.id))}</div>
        ${x.trovata ? '<div class="cia">✓ trovata!</div>' : x.pct != null ? `<div class="barra" style="width:${Math.max(4, x.pct)}%"></div>` : '<div class="smo pulsa" style="font-size:1vw">sta pensando…</div>'}</div>
        <div class="s oro" style="font-size:1.9vw">${x.trovata ? "✦" : (x.pct >= 80 ? "✦ " : "") + pct(x.pct)}</div></div>`).join("")}</div></div>`;
  }
  if (R.tipo === "telepatia") {
    if (svela) return `<div class="corpo" style="flex-direction:column"><div class="tag">Il tema era</div><div class="s" style="font-size:3.4vw">${esc(R.tema)}</div>
      <div class="griglia" style="grid-template-columns:repeat(4,1fr)">${R.scritto.map((x) => `<div class="pan carta entra" style="flex-direction:column;text-align:center">
        <img class="av" src="${imgAv(avDi(st, x.id))}" alt=""><div>${esc(nomeDi(st, x.id))}</div><div class="s oro" style="font-size:2.4vw">${x.parola ? "«" + esc(x.parola) + "»" : "—"}</div><div>${punti(x.id)}</div></div>`).join("")}</div></div>`;
    return `<div class="corpo" style="flex-direction:column"><div class="tag">Telepatia · scrivete di nascosto la prima parola che vi viene in mente</div>
      <div class="pan" style="padding:2vw;text-align:center;margin:1vw 0"><div class="s" style="font-size:4.4vw">${esc(R.tema)}</div></div>${spuntati(R.scritto)}</div>`;
  }
  if (R.tipo === "impostore") {
    if (st.fase === "gioco") return `<div class="corpo" style="flex-direction:column"><div class="s" style="font-size:3.4vw">Tutti conoscono la parola… tranne uno.</div>
      <div class="smo" style="margin:1vw 0">Guardate il vostro telefono di nascosto e scrivete un'associazione. Chi finge?</div>${spuntati(R.associazioni)}</div>`;
    const lista = `<div style="display:flex;flex-direction:column;gap:.8vw;margin-top:1vw">${R.associazioni.map((x) => `<div class="pan carta">
      <img class="av" src="${imgAv(avDi(st, x.id))}" alt=""><div style="flex:1;font-size:1.9vw"><b>${esc(nomeDi(st, x.id))}</b> · «${esc(x.testo ?? "…")}»</div>
      ${svela ? `<div class="s oro" style="font-size:1.8vw">${R.conta?.[x.id] ? "✧ " + R.conta[x.id] : ""}</div>` : `<div class="${R.votato.find((y) => y.id === x.id)?.fatto ? "cia" : "smo"}">${R.votato.find((y) => y.id === x.id)?.fatto ? "ha votato ✓" : ""}</div>`}</div>`).join("")}</div>`;
    if (st.fase === "vota") return `<div class="corpo" style="flex-direction:column"><div class="s" style="font-size:3.4vw">Chi è l'impostore? Votate dal telefono</div>${lista}</div>`;
    if (st.fase === "ultima") return `<div class="corpo" style="flex-direction:column;align-items:center;text-align:center;justify-content:center">
      <div class="s titolone">Preso! È ${esc(nomeDi(st, R.impostore))}</div><div class="pan" style="padding:1.4vw 2vw;font-size:2vw;margin-top:1vw">Ultima possibilità: se indovina la parola, si salva!</div></div>`;
    return `<div class="corpo" style="flex-direction:column"><div class="s" style="font-size:3.4vw">${R.preso ? "Scoperto" : "L'ha fatta franca"}: era ${esc(nomeDi(st, R.impostore))}! ${punti(R.impostore)}</div>
      <div class="smo" style="font-size:1.8vw">La parola era <b class="oro">${esc(R.parola).toUpperCase()}</b>${R.ultima ? ` · l'impostore ha detto «${esc(R.ultima.parola)}» ${R.ultima.giusta ? "✓ e si salva!" : "✗"}` : ""}</div>${lista}</div>`;
  }
  if (R.tipo === "scrivi_vota") {
    if (st.fase === "gioco") return `<div class="corpo" style="flex-direction:column"><div class="tag">Scrivete dal telefono</div>
      <div class="pan" style="padding:2vw;text-align:center;margin:1vw 0"><div class="s" style="font-size:3.6vw">${esc(R.spunto)}</div></div>${spuntati(R.scritto)}</div>`;
    const lettere = "ABCDEFGHIJ";
    return `<div class="corpo" style="flex-direction:column"><div class="s" style="font-size:2.8vw">${esc(R.spunto)}</div>
      <div class="tag" style="margin-top:.6vw">${svela ? "I voti" : "Votate la migliore dal telefono (non la vostra)"}</div>
      <div style="display:flex;flex-direction:column;gap:.8vw;margin-top:1vw">${(R.risposte || []).map((x, i) => `<div class="pan carta entra" style="animation-delay:${i * 90}ms">
        <div class="s oro" style="font-size:2.4vw;width:3vw">${svela ? "" : lettere[i]}</div>${svela ? `<img class="av" src="${imgAv(avDi(st, x.id))}" alt="">` : ""}
        <div style="flex:1;font-size:2vw">«${esc(x.testo)}»${svela ? ` <span class="smo">· ${esc(nomeDi(st, x.id))}</span>` : ""}</div>
        ${svela ? `<div class="s oro" style="font-size:1.9vw">${x.voti ? "✧ " + x.voti : ""} ${punti(x.id)}</div>` : ""}</div>`).join("")}</div></div>`;
  }
  if (R.tipo === "momento") {
    const testo = R.scelta != null ? R.opzioni[R.scelta] : null;
    if (testo != null && (svela || !R.sceglie)) return `<div class="corpo" style="flex-direction:column;align-items:center;justify-content:center;text-align:center">
      <div class="tag rosa"> ${esc(R.titolo)}</div><div class="s entra" style="font-size:4.6vw;max-width:80vw">${esc(testo)}</div></div>`;
    return `<div class="corpo" style="flex-direction:column;align-items:center;justify-content:center;text-align:center">
      <div class="tag rosa"> ${esc(R.titolo)}</div><div class="s" style="font-size:3.6vw">${esc(nomeDi(st, R.sceglie))} sta scegliendo…</div>
      <div class="pan" style="padding:1.4vw 2vw;margin-top:1vw;font-size:2vw;line-height:1.6;text-align:left">${R.opzioni.map((t, i) => `<div>${"ABCDEF"[i]} · ${esc(t)}</div>`).join("")}</div>
      <div class="smo" style="margin-top:1vw">Sfide leggere: si possono sempre saltare.</div></div>`;
  }
  return `<div class="corpo"><div class="s">…</div></div>`;
}

// ------------------------------------------------------------ TELEFONO
function telefono(codice) {
  const chiave = "party-g-" + codice;
  let aperta = false;
  let io = uid ? {id:uid} : leggi(chiave), ultimo = null, avatar = io?.avatar || AVATAR[Math.floor(Math.random() * AVATAR.length)], errore = "", nonTrovata = null;
  colleg = new Collegamento(codice, () => io ? { ruolo: "tel", id: io.id, chiave: io.chiave } : { ruolo: "spettatore" }, (st, err) => {
    if (!st) { nonTrovata = err; return disegnaTel(); }
    nonTrovata=null; if (st.fase !== ultimo?.fase || st.indice !== ultimo?.indice) aperta = false;
    if (st.fase === "attesa") ruoloVisto.clear();
    ultimo = st;
    if (io && st.io == null && st.fase !== "attesa") { /* chiave vecchia di un'altra serata con lo stesso codice */ }
    disegnaTel();
  });
  colleg.parti();
  const mostraErrore = (r) => { errore = r?.errore || ""; disegnaTel(); if (errore) setTimeout(() => { errore = ""; disegnaTel(); }, 3500); };

  document.addEventListener("click", async (e) => {
    const b = e.target.closest("[data-az]");
    if (!b) return;
    const az = b.dataset.az;
    if (az === "indietro") {e.preventDefault(); terminaTelefono();return} if (az === "carta") { aperta = !aperta; return disegnaTel(); }
    if (az === "missione" && ultimo?.io?.missione) {
      aperta = false;
      return mostraErrore(await colleg.manda({ t: "missione", fatta: !ultimo.io.missione.fatta }));
    }
    if (az === "avatar") { avatar = b.dataset.id; return disegnaTel(); }
    if (az === "chiudi-invito") { scrivi("party-invito-chiuso", true); return disegnaTel(); }
    if (az === "schermo-intero") { schermoIntero(); scrivi("party-invito-chiuso", true); return disegnaTel(); }
    if (az === "entra") {
      const nome = document.getElementById("nome").value.trim();
      if (!nome) return mostraErrore({ errore: "Scrivi il tuo nome." });
      b.disabled = true;
      const r = await colleg.manda({ t: "entra", nome, avatar });
      if (r.id) { io = { id: r.id, chiave: r.chiave, avatar }; if(!uid)scrivi(chiave,io); scrivi("party-nome", nome); colleg.manda({ t: "ciao" }); }
      return mostraErrore(r);
    }
    if (az === "offerta") {
      b.disabled = true;
      const r = await colleg.manda({ t: "scelta", scelta: b.dataset.turno, testo: b.dataset.num });
      b.disabled = false;
      return mostraErrore(r);
    }
    if (az === "manda") {
      const el = document.getElementById("testo"), testo = el.value.trim();
      if (!testo) return;
      b.disabled = true;
      const r = await colleg.manda({ t: "risposta", testo, scelta: b.dataset.turno });
      b.disabled = false;
      if (!r.errore) { const attuale = document.getElementById("testo"); if (attuale?.value.trim() === testo) attuale.value = ""; if (r.pct != null) void 0; }
      return mostraErrore(r);
    }
    if (az === "ruolo") { const k = ultimo?.indice; if (ruoloVisto.has(k)) ruoloVisto.delete(k); else ruoloVisto.add(k); return disegnaTel(); }
    if (az === "voto") return mostraErrore(await colleg.manda({ t: "voto", voto: b.dataset.id }));
    if (az === "scelta") return mostraErrore(await colleg.manda({ t: "scelta", scelta: +b.dataset.i }));
    if (az === "condividi") {
      const testo = b.dataset.testo;
      try { await navigator.clipboard.writeText(testo); b.textContent = "Riepilogo copiato"; }
      catch { b.textContent = testo; } return;
    }
    if (az === "esci") { if (confirm("Vuoi uscire dalla serata?")) { await colleg.manda({ t: "esci" }); sessionStorage.removeItem("ce-festa-"+chiave); terminaTelefono(); } return; }
    const extra = {}; if (b.dataset.id) extra.id = b.dataset.id; if (b.dataset.acceso) extra.acceso = b.dataset.acceso === "1";
    mostraErrore(await colleg.manda({ t: az, ...extra }));
  });
  document.addEventListener("keydown", (e) => { if (e.key === "Enter" && e.target.id === "testo") document.querySelector('[data-az="manda"]')?.click(); });

  function disegnaTel() {
    const st = ultimo;
    if (nonTrovata) return disegna(`<div class="tel"><div class="s" style="font-size:24px">Serata non trovata</div><p class="smo">${esc(nonTrovata)}</p><a class="btn" href="#" data-az="indietro">Torna indietro</a></div>`);
    if (!st) return disegna(`<div class="tel"><p class="smo pulsa">Mi collego alla serata ${esc(codice)}…</p></div>`);
    sfondo(SFONDI[tipoSfondo(st)] || "lanterne");
    const me = st.io;
    const err = `<div class="errore">${esc(errore)}</div>`;
    const testa = me ? `<div class="testa"><img class="av" style="width:44px;height:44px" src="${imgAv(avDi(st, me.id))}" alt="">
      <div style="flex:1"><div style="font-weight:700">${esc(me.nome)}${me.capo ? " ✧" : ""}</div><div class="tag" style="font-size:11px">${st.round ? "Round " + (st.numeroRound ?? st.indice + 1) + " · " + esc(st.round.titolo) : "Serata " + st.codice}</div></div>
      ${st.fase !== "attesa" && st.fase !== "fine" ? orologio(st) : ""}</div>` : "";
    const capoAvanti = me?.capo && !window.astaParty.attiva(st) && !["attesa", "fine"].includes(st.fase) ? `<button class="btn chiaro" data-az="avanti" style="margin-top:auto">Avanti (sei il capo)</button>` : "";
    if (!me) {
      if(st.giocatori.some(g=>g.avatar===avatar)) avatar=AVATAR.find(v=>!st.giocatori.some(g=>g.avatar===v))
      if (st.fase !== "attesa") return disegna(`<div class="tel"><div class="s" style="font-size:24px">La serata è già cominciata</div><p class="smo">Aspetta la prossima, oppure chiedi al capo una rivincita.</p></div>`);
      const presi = new Set(st.giocatori.map((g) => g.avatar));
      return disegna(`<div class="tel entra"><div class="testa"><img class="logo" src="${LOGO}" alt=""><div class="s" style="font-size:24px">Allusive Party</div></div>
        <div class="smo" style="font-size:14px">Serata ${esc(st.codice)} · dal browser, senza app</div>
        <div class="tag">Il tuo nome</div><input class="campo" id="nome" maxlength="16" autocomplete="nickname" placeholder="Come ti chiamano?" value="${esc(leggi("party-nome") || "")}">
        <div class="tag">Il tuo personaggio</div>
        <div class="avatari">${AVATAR.map((a) => `<img src="${imgAv(a)}" alt="${a}" data-az="avatar" data-id="${a}" class="${a === avatar ? "su" : presi.has(a) ? "preso" : ""}">`).join("")}</div>
        <div class="pan" style="padding:14px;font-size:15px;line-height:1.5"> Guarda la TV: domande e classifica sono lì. Il telefono serve per scrivere e votare.</div>
        <button class="btn" data-az="entra">Entra nella serata</button>${err}</div>`);
    }
    let corpo = "";
    const R = st.round;
    if (st.fase === "attesa") {
      corpo = me.capo ? `<div class="s" style="font-size:26px">Sei il capo della serata ✧</div>
        ${catalogo(st)}
        <div class="smo">${st.serata.round.map(esc).join(" · ")}</div>
        <p class="smo">${st.giocatori.length === 1 ? "Per ora ci sei solo tu." : st.giocatori.length + " giocatori dentro."}</p>
        <button class="btn" data-az="avvia" ${st.giocatori.length < 2 || window.astaParty.occorrono(st) ? "disabled" : ""}>${window.astaParty.occorrono(st) ? "Servono due telefoni collegati per squadra" : st.giocatori.length < 2 ? "Aspetta almeno un altro giocatore" : "Via!"}</button>`
        : `<div class="s" style="font-size:26px">Sei dentro! </div><p class="smo">Guarda la TV. Si comincia quando ${esc(st.giocatori.find((g) => g.capo)?.nome || "il capo")} preme «Via!».</p>`;
      corpo = invitoSchermo() + corpo;
    } else if (st.fase === "presenta") {
      corpo = `<div class="tag">Round ${(st.numeroRound ?? st.indice + 1)} di ${st.totale}</div><div class="s grande">${esc(R.titolo)}</div><p style="line-height:1.5">${esc(R.testo)}</p><p class="smo"> Guarda la TV…</p>`;
    } else if (st.squadreAsta && st.fase === "svela") {
      corpo = telSvela(st, me) + `<b class="oro">Sole ${st.squadreAsta[0].punti} · Luna ${st.squadreAsta[1].punti}</b>`;
    } else if (st.squadreAsta && st.fase === "fine") {
      corpo = window.astaParty.vista(st, me, esc) +
        (st.missioni ? `<details><summary>Rivela le missioni segrete</summary>${carteFinali(st)}</details>` : "") +
        (me.capo ? `<button class="btn" data-az="rivincita">Rivincita</button>` : `<p class="smo">Il capo può lanciare la rivincita.</p>`);
    } else if (st.fase === "classifica" || st.fase === "svela") {
      const o = ordinati(st), g = o.find(x => x.id === me.id);
      const posizione = g ? g.posto + "°" + (condiviso(o,g) ? " a pari merito" : "") : "–";
      corpo = `<div class="tag">${st.fase === "svela" ? "Fine round" : "Classifica"}</div><div class="s grande">${g?.ultimiPunti ? "+" + g.ultimiPunti + " punti" : "Nessun punto stavolta"}</div>
        <p>Sei <b class="oro">${posizione}</b> con <b class="oro">${g?.punti ?? 0}</b> punti.</p><p class="smo"> Guarda la TV…</p>${telSvela(st, me)}`;
    } else if (st.fase === "fine") {
      const o = ordinati(st), g = o.find(x => x.id === me.id);
      const miei = (st.titoli || []).filter(t => t.id === me.id);
      const pari = g && condiviso(o,g) ? " a pari merito" : "";
      const titolo = !g ? "Classifica" : g.posto === 1 ? "Hai vinto" + pari + "! ✧" : "Sei " + g.posto + "°" + pari;
      const podio = o.filter(x => x.posto <= 3).map(x => medaglia(x.posto - 1) + " " + x.nome).join(" ");
      const esito = !g ? "" : (g.posto === 1 ? "ho vinto la serata" : g.posto + "° su " + o.length) + pari + " con " + g.punti + " punti! ";
      const testo = "Allusive Party: " + esito + "✧ " + podio;
      corpo = `<div class="tag">Fine serata</div><div class="s grande">${titolo}</div>
        <div class="pan" style="padding:14px;line-height:1.7">${o.map(x => `<div>${medaglia(x.posto - 1)} ${esc(x.nome)} · ${x.punti}</div>`).join("")}</div>
        ${miei.map((t) => `<div class="pan" style="padding:12px"><b>${esc(t.nome)}${t.pari ? " · a pari merito" : ""}</b> · ${esc(t.testo)}</div>`).join("")}
        ${st.missioni ? `<details><summary>Rivela le missioni segrete</summary>${carteFinali(st)}</details>` : ""}
        <button class="btn" data-az="condividi" data-testo="${esc(testo)}">Copia il riepilogo</button>
        ${me.capo ? `<button class="btn chiaro" data-az="rivincita">Rivincita con gli stessi giocatori</button>` : `<p class="smo">Il capo può lanciare la rivincita.</p>`}`;
    } else corpo = telRound(st, me);
    const m = me?.missione;
    const carta = !m ? "" : `<div class="segreto"><button class="chip" data-az="carta" aria-expanded="${aperta}">${aperta ? "Nascondi" : "✧ Missione segreta"}${m.fatta ? " ✓" : ""}</button>
      ${aperta ? `<div class="pan"><b class="oro">${m.traditore ? "Sei il traditore" : "Solo per te"}</b><p>${esc(m.testo)}</p>
      <button class="chip" data-az="missione">${m.fatta ? "Annulla conferma" : "Missione compiuta"}</button></div>` : ""}</div>`;
    disegna(`<div class="tel">${testa}${carta}${corpo}${err}${capoAvanti}<button class="chip" data-az="esci" style="align-self:center;opacity:.6;font-size:13px;margin-top:${capoAvanti ? "4px" : "auto"}">Esci dalla serata</button></div>`);
    window.disegnoParty.monta(st, me, a => colleg.manda(a));
  }
}

function telSvela(st, me) {
  const R = st.round;
  if (!R || st.fase !== "svela") return "";
  if (st.round.tipo === "asta") return window.astaParty.vista(st, me, esc);
  if (st.round.tipo === "disegno") return window.disegnoParty.tel(st, me, esc);
  const extra = votoTraditore(st, me) || window.attivitaParty.tel(st, me, esc);
  if (extra) return extra;
  if (R.tipo === "indovina") return `<div class="pan" style="padding:12px">La parola era <b class="oro">${esc(R.soluzione)}</b></div>`;
  if (R.tipo === "impostore") return `<div class="pan" style="padding:12px">L'impostore era <b class="oro">${esc(nomeDi(st, R.impostore))}</b> · parola: <b>${esc(R.parola)}</b></div>`;
  return "";
}

function telRound(st, me) {
  if (st.round.tipo === "asta") return window.astaParty.vista(st, me, esc);
  if (st.round.tipo === "disegno") return window.disegnoParty.tel(st, me, esc);
  const extra = votoTraditore(st, me) || window.attivitaParty.tel(st, me, esc);
  if (extra) return extra;
  const R = st.round, nasc = ruoloVisto.has(st.indice) ? "" : " nascosto", inviaBox = (ph, max = 40) => `<input class="campo" id="testo" maxlength="${max}" placeholder="${esc(ph)}" autocomplete="off" autocapitalize="off" spellcheck="false" enterkeyhint="send">
    <button class="btn" data-az="manda">Manda</button>`;
  if (R.tipo === "indovina") {
    if (R.trovata) return `<div class="s grande">L'hai trovata! ✦</div><p>Era <b class="oro">${esc(R.miei?.find((t) => t.pct >= 100)?.parola || "")}</b>. Aspetta gli altri…</p>`;
    return `<div class="s" style="font-size:28px">La tua parola</div><div class="smo" style="font-size:14px">Gli indizi sono sulla TV </div>${inviaBox("Scrivi una parola…")}
      <div class="tag" style="margin-top:6px">I tuoi tentativi (solo tu li vedi)</div>
      <div style="font-size:18px;line-height:1.8">${(R.miei || []).map((t) => `«${esc(t.parola)}» · <span class="${t.pct >= 70 ? "oro" : ""}">${pct(t.pct)}</span>`).join("<br>") || '<span class="smo">Nessuno ancora</span>'}</div>`;
  }
  if (R.tipo === "telepatia") return `<div class="tag">Telepatia</div><div class="pan" style="padding:16px;text-align:center"><div class="s" style="font-size:26px">${esc(R.tema)}</div></div>
    ${R.mia ? `<p>Hai scritto <b class="oro">«${esc(R.mia)}»</b>. Puoi ancora cambiarla.</p>` : `<p class="smo">La prima parola che ti viene in mente. Gli altri non la vedono.</p>`}${inviaBox("La prima parola…")}`;
  if (R.tipo === "impostore") {
    const carta = `<button class="pan scelta" data-az="ruolo" style="flex-direction:column;justify-content:center;min-height:110px">
      <div class="tag">Il tuo ruolo · tocca per vedere</div><div class="segreto${nasc} s oro" style="font-size:34px;text-align:center">${R.ruolo === "impostore" ? "Sei l'impostore! " : esc(R.parola).toUpperCase()}</div>
      <div class="segreto${nasc} smo" style="font-size:12px">${R.ruolo === "impostore" ? "Non conosci la parola: ascolta gli altri e fingi." : "Non farti scoprire dall'impostore. Copri lo schermo "}</div></button>`;
    if (st.fase === "gioco") return carta + (R.mia ? `<p>Hai scritto <b class="oro">«${esc(R.mia)}»</b>. Puoi cambiarla.</p>` : `<p class="smo">Scrivi un'associazione con la parola (non la parola!).</p>`) + inviaBox("Un'associazione…", 30);
    if (st.fase === "vota") return `<div class="s" style="font-size:26px">Chi finge?</div><p class="smo" style="font-size:14px">Vota in segreto.</p>
      ${R.associazioni.filter((x) => x.id !== me.id).map((x) => `<button class="pan scelta ${R.mioVoto === x.id ? "su" : ""}" data-az="voto" data-id="${esc(x.id)}">
        <img class="av" style="width:40px;height:40px" src="${imgAv(avDi(st, x.id))}" alt=""><div style="flex:1">${esc(nomeDi(st, x.id))} · «${esc(x.testo ?? "…")}»</div>${R.mioVoto === x.id ? "✧" : ""}</button>`).join("")}`;
    if (st.fase === "ultima") return R.ruolo === "impostore"
      ? `<div class="s" style="font-size:26px">Ti hanno scoperto!</div><p>Ultima possibilità: indovina la parola per salvarti.</p>${inviaBox("La parola segreta…")}`
      : `<div class="s" style="font-size:26px">Preso!</div><p class="smo">L'impostore prova a indovinare la parola…</p>`;
  }
  if (R.tipo === "scrivi_vota") {
    if (st.fase === "gioco") return `<div class="pan" style="padding:16px"><div class="s" style="font-size:24px">${esc(R.spunto)}</div></div>
      ${R.mia ? `<p>Hai scritto <b class="oro">«${esc(R.mia)}»</b>. Puoi cambiarla.</p>` : ""}${inviaBox("La tua risposta…", 60)}`;
    if (st.fase === "vota") return `<div class="s" style="font-size:24px">Vota la migliore</div><p class="smo" style="font-size:14px">Non puoi votare la tua.</p>
      ${(R.risposte || []).filter((x) => x.id !== me.id).map((x) => `<button class="pan scelta ${R.mioVoto === x.id ? "su" : ""}" data-az="voto" data-id="${esc(x.id)}"><div style="flex:1">«${esc(x.testo)}»</div>${R.mioVoto === x.id ? "✧" : ""}</button>`).join("")}`;
  }
  if (R.tipo === "momento") {
    if (st.fase === "scelta" && R.sceglie === me.id) return `<div class="s" style="font-size:26px">Scegli tu! </div>
      ${R.opzioni.map((t, i) => `<button class="pan scelta" data-az="scelta" data-i="${i}"><b class="oro">${"ABCDEF"[i]}</b><div style="flex:1">${esc(t)}</div></button>`).join("")}`;
    return `<div class="s" style="font-size:24px"> ${esc(R.titolo)}</div><p class="smo">${R.sceglie && R.scelta == null ? esc(nomeDi(st, R.sceglie)) + " sta scegliendo…" : " Guarda la TV"}</p>`;
  }
  return `<p class="smo"> Guarda la TV</p>`;
}

