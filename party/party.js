// Allusive Party: pagina unica per la home, la TV (tabellone) e il telefono (tastiera).
//   cindrime.eu/party/        → home: «Organizza la serata» o «Ho un codice»
//   cindrime.eu/party/tv      → questo schermo diventa la TV della serata creata qui
//   cindrime.eu/party/12345   → il telefono entra nella serata 12345 (è l'indirizzo del QR)
// Le regole stanno sul server (eco/party_motore.js); qui si disegna solo quello che il server manda.
(() => {
"use strict";
const G = "/gioco/assets/assets/grafica/";
const AVATAR = ["bardo", "astronoma", "drago", "bibliotecaria", "detective", "alchimista", "cartografo", "cavaliere_lunare", "fenice",
  "gatta_astronauta", "giardiniera_lunare", "gufo", "lupo_argento", "maga_stelle", "monaco", "oracolo", "pilota", "pirata_cielo", "robot", "sirena", "viaggiatrice", "volpe"];
const SFONDI = { asta:"arena", chi_di_noi:"ruota_astrale", processo:"castello", mimo:"arena", intesa:"osservatorio", storia:"lanterne", non_ridere:"anfiteatro", disegno:"osservatorio", traditore:"carte", attesa: "lanterne", indovina: "osservatorio", telepatia: "ruota_astrale", impostore: "carte", scrivi_vota: "castello", momento: "arena", classifica: "anfiteatro", fine: "anfiteatro" };
const LOGO = G + "marchio/a_allusive.png";
const $app = document.getElementById("app");
const esc = (x) => String(x ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const imgAv = (a) => a && AVATAR.includes(a) ? G + "avatar/avatar_" + a + ".webp" : G + "arte/avatar.webp";
const pct = (x) => x == null ? "–" : (x >= 100 ? "100%" : (Math.round(x * 10) / 10).toString().replace(".", ",") + "%");
const sfondo = (nome) => { document.getElementById("sfondo").style.backgroundImage = "url(" + G + "arte/" + nome + ".webp)"; };
const leggi = (k) => { try { return JSON.parse(localStorage.getItem(k) || "null"); } catch { return null; } };
const scrivi = (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); } catch {} };

// ------------------------------------------------------------ collegamento al server (WebSocket, se no HTTP ogni secondo)
class Collegamento {
  constructor(codice, chi, quandoStato) {
    Object.assign(this, { codice, chi, quandoStato, ws: null, attesa: new Map(), n: 0, cadute: 0, http: false, scarto: 0 });
  }
  base() { return "/api/party/" + this.codice; }
  parti() {
    if (!("WebSocket" in window) || this.cadute >= 2) return this.passaHttp();
    let aperto = false;
    try { this.ws = new WebSocket((location.protocol === "https:" ? "wss://" : "ws://") + location.host + this.base() + "/ws"); }
    catch { this.cadute++; return this.parti(); }
    const prova = setTimeout(() => { if (!aperto) { try { this.ws.close(); } catch {} } }, 5000);
    this.ws.onopen = () => { aperto = true; clearTimeout(prova); this.cadute = 0; this.manda({ t: "ciao" }); };
    this.ws.onmessage = (e) => {
      let m; try { m = JSON.parse(e.data); } catch { return; }
      if (m.t === "stato") this.ricevi(m.stato);
      if (m.t === "esito") { if (m.stato) this.ricevi(m.stato); const f = this.attesa.get(m.n); if (f) { this.attesa.delete(m.n); f(m); } }
    };
    this.ws.onclose = () => {
      clearTimeout(prova);
      for (const f of this.attesa.values()) f({ errore: "Connessione persa, riprova." });
      this.attesa.clear();
      if (!aperto) this.cadute++;
      setTimeout(() => this.parti(), aperto ? 800 : 300);
    };
    clearInterval(this.ping);
    this.ping = setInterval(() => { if (this.ws?.readyState === 1) this.ws.send('{"azione":{"t":"ping"}}'); }, 25000);
  }
  passaHttp() {
    if (this.http) return;
    this.http = true;
    const giro = async () => {
      try {
        const q = new URLSearchParams({ ruolo: this.chi().ruolo || "", id: this.chi().id || "", chiave: this.chi().chiave || "" });
        const r = await fetch(this.base() + "/stato?" + q, { cache: "no-store" });
        const j = await r.json();
        if (j.stato) this.ricevi(j.stato); else if (r.status === 404) this.quandoStato(null, j.errore);
      } catch {}
      setTimeout(giro, 1000);
    };
    giro();
  }
  ricevi(st) { this.scarto = st.ora - Date.now(); this.quandoStato(st); }
  ora() { return Date.now() + this.scarto; }
  manda(azione) {
    const b = { ...this.chi(), azione };
    if (this.ws?.readyState === 1) {
      const n = ++this.n;
      return new Promise((ok) => { this.attesa.set(n, ok); this.ws.send(JSON.stringify({ ...b, n })); setTimeout(() => { if (this.attesa.delete(n)) ok({ errore: "Il server non risponde, riprova." }); }, 10000); });
    }
    return fetch(this.base() + "/azione", { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(b) })
      .then((r) => r.json()).then((j) => { if (j.stato) this.ricevi(j.stato); return j; }).catch(() => ({ errore: "Connessione persa, riprova." }));
  }
}

// ------------------------------------------------------------ tempo che resta (si aggiorna da solo)
let colleg = null;
const ruoloVisto = new Set(); // round in cui il telefono mostra il ruolo segreto
setInterval(() => {
  for (const el of document.querySelectorAll("[data-scade]")) {
    const s = Math.max(0, Math.ceil((+el.dataset.scade - (colleg ? colleg.ora() : Date.now())) / 1000));
    el.textContent = Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    window.contoParty.tick(el, s);
    if (el.closest(".tv")) window.regiaParty.volata?.(s<=5 && ["gioco","scelta","vota","ultima"].includes(el.dataset.fase));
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
  const scaletta = $app.querySelector?.(".scaletta")?.open;
  $app.innerHTML = html;
  if (scaletta && $app.querySelector(".scaletta")) $app.querySelector(".scaletta").open=true;
  for (const [k, v] of Object.entries(valori)) { const el = document.getElementById(k); if (el && !el.value) el.value = v; }
  if (id) { const el = document.getElementById(id); if (el) { el.focus(); if (val != null && el.value === val && sel != null) try { el.setSelectionRange(sel, sel); } catch {} } }
}

// ------------------------------------------------------------ schermo intero e schermo sempre acceso
const daHome = () => navigator.standalone === true || matchMedia("(display-mode: standalone), (display-mode: fullscreen)").matches;
const iPhone = () => /iPhone|iPod/.test(navigator.userAgent);
const puoSchermoIntero = () => !!(document.fullscreenEnabled || document.webkitFullscreenEnabled);
function schermoIntero() {
  const el = document.documentElement;
  if (document.fullscreenElement || document.webkitFullscreenElement) return;
  (el.requestFullscreen?.({ navigationUI: "hide" }) || el.webkitRequestFullscreen?.())?.catch?.(() => {});
}
// lo schermo non si spegne durante la serata (dove il browser lo permette); si richiede di nuovo quando si torna sulla pagina
let blocco = null;
async function tieniAcceso() { try { if (!blocco && navigator.wakeLock && document.visibilityState === "visible") { blocco = await navigator.wakeLock.request("screen"); blocco.addEventListener("release", () => { blocco = null; }); } } catch {} }
document.addEventListener("visibilitychange", tieniAcceso);
document.addEventListener("pointerdown", tieniAcceso, { once: false, passive: true });
// niente zoom con due dita o doppio tocco su iPhone (Safari ignora user-scalable=no)
document.addEventListener("gesturestart", (e) => e.preventDefault());
let ultimoTocco = 0;
document.addEventListener("touchend", (e) => { const t = Date.now(); if (t - ultimoTocco < 300 && !e.target.closest("input")) e.preventDefault(); ultimoTocco = t; }, { passive: false });

// invito sul telefono, una volta entrati: iPhone → «Aggiungi alla schermata Home»; Android → tasto schermo intero
function invitoSchermo() {
  if (daHome() || leggi("party-invito-chiuso")) return "";
  if (iPhone()) return `<div class="pan invito"><div style="flex:1">📲 <b>Schermo intero:</b> tocca <b>Condividi</b> (il quadrato con la freccia ⬆️) in basso e poi <b>«Aggiungi alla schermata Home»</b>. Riapri la serata dall'icona: niente più barra di Safari.</div><button data-az="chiudi-invito" aria-label="Chiudi">✕</button></div>`;
  if (puoSchermoIntero()) return `<div class="pan invito"><div style="flex:1">📲 Gioca a <b>schermo intero</b>, senza la barra del browser.</div><button data-az="schermo-intero" class="chip su" style="font-size:14px;color:#1b1230">Attiva</button></div>`;
  return "";
}

// ------------------------------------------------------------ HOME
async function home() {
  sfondo("lanterne");
  let attivo = true;
  try { attivo = (await (await fetch("/api/party/config", { cache: "no-store" })).json()).attivo !== false; } catch {}
  disegna(`<div class="tel entra ingresso">
    <div class="testa"><img class="logo" src="${LOGO}" alt=""><h1 class="s">Allusive Party</h1></div>
    <div class="invito-party">
      <div class="tag">Da 2 a 10 giocatori</div>
      <p class="s">Una serata sotto le stelle</p>
      <p>Un tabellone per tutti e un telefono a testa. Bastano i browser, senza account.</p>
    </div>
    ${attivo ? `<section class="pan organizza">
      <h2 class="s">Sulla TV o sul computer</h2>
      <p>Apri qui il tabellone. Gli amici entreranno col QR o con il codice sullo schermo.</p>
      <button class="btn" id="crea">Crea la serata</button><div class="errore" role="alert" id="err1"></div></section>` :
      `<section class="pan organizza"><h2 class="s">Nuove serate in pausa</h2><p>Se hai già una stanza, usa il codice per rientrare.</p></section>`}
    <section class="pan unisciti">
      <h2 class="s"><label for="codice">Sul tuo telefono</label></h2>
      <p>Inserisci il codice di 5 cifre che vedi sulla TV.</p>
      <input class="campo" id="codice" inputmode="numeric" maxlength="5" placeholder="· · · · ·" autocomplete="off" aria-describedby="err2">
      <button class="btn chiaro" id="vai">Entra nella sala</button><div class="errore" role="alert" id="err2"></div></section>
    <a class="oro ritorna" href="/gioco/">Torna ad Allusive</a>
  </div>`);
  const crea = document.getElementById("crea");
  if (crea) crea.onclick = async () => {
    crea.disabled = true; crea.textContent = "Preparo la sala…";
    try {
      const r = await fetch("/api/party/crea", { method: "POST", headers: { "content-type": "application/json" }, body: "{}" });
      const j = await r.json();
      if (!j.codice) throw Error(j.errore || "Non riesco a creare la serata.");
      scrivi("party-tv", { codice: j.codice, tv: j.tv });
      location.href = "/party/tv";
    } catch {
      document.getElementById("err1").textContent = "Non riesco ad aprire la sala. Controlla la connessione e riprova.";
      crea.disabled = false; crea.textContent = "Crea la serata";
    }
  };
  const vai = () => {
    const c = document.getElementById("codice").value.replace(/\D/g, "");
    if (c.length !== 5) { document.getElementById("err2").textContent = "Il codice ha 5 cifre."; return; }
    location.href = "/party/" + c;
  };
  document.getElementById("vai").onclick = vai;
  document.getElementById("codice").onkeydown = (e) => { if (e.key === "Enter") vai(); };
}

// ------------------------------------------------------------ pezzi comuni
const nomeDi = (st, id) => st.giocatori.find((g) => g.id === id)?.nome ?? "?";
const avDi = (st, id) => st.giocatori.find((g) => g.id === id)?.avatar;
// Il fallback serve anche durante un aggiornamento a serata iniziata.
function risalita(st, id) {
  const n = st.risalite?.[id];
  return Number.isInteger(n) && n > 0 ? '<span class="cia" aria-label="Risalita di ' + n + (n === 1 ? ' posto' : ' posti') + '"> ↑' + n + '</span>' : "";
}
const ordinati = st => [...st.giocatori].sort((a, b) => b.punti - a.punti)
  .map((g, _, tutti) => ({...g, posto: g.posto ?? 1 + tutti.filter(x => x.punti > g.punti).length}));
const condiviso = (o, g) => o.some(x => x.id !== g.id && x.posto === g.posto);
const medaglia = (i) => ["🥇", "🥈", "🥉"][i] || (i + 1) + "°";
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

function tv() {
  for (const evento of ["pointerdown", "keydown"]) document.addEventListener(evento, (e) => { if (!e.target.closest?.("#regia")) window.regiaParty.attiva(); }, { once: true });
  const dati = leggi("party-tv");
  if (!dati?.codice) { location.href = "/party/"; return; }
  colleg = new Collegamento(dati.codice, () => ({ ruolo: "tv", chiave: dati.tv }), (st, err) => st ? disegnaTv(st) : disegna(`<div class="tel"><p>${esc(err)}</p><a class="btn" href="/party/">Nuova serata</a></div>`));
  colleg.parti();
  // la TV va a schermo intero al primo clic/tasto (i browser lo permettono solo dopo un gesto) e col tasto F
  document.addEventListener("pointerdown", schermoIntero, { once: true });
  document.addEventListener("keydown", (e) => { if (e.key === "f" || e.key === "F" || e.key === "Enter") schermoIntero(); });
  document.addEventListener("click", async (e) => {
    const b = e.target.closest("[data-az]");
    if (!b) return;
    if (b.dataset.az === "pagina") { clearTimeout(timerFinale); paginaFinale = 1 - paginaFinale; disegnaTv(ultimaTv); return; }
    if (b.dataset.az === "nuova") { localStorage.removeItem("party-tv"); location.href = "/party/"; return; }
    if (b.dataset.az === "schermo") { schermoIntero(); return; }
    const az = { t: b.dataset.az }; if (b.dataset.id) az.id = b.dataset.id; if (b.dataset.acceso) az.acceso = b.dataset.acceso === "1";
    await colleg.manda(az);
  });
}

function qrSvg(testo) {
  try { const q = qrcode(0, "M"); q.addData(testo); q.make(); return q.createSvgTag({ cellSize: 4, margin: 0, scalable: true }); }
  catch { return ""; }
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

let timerRicordo;
function mostraRicordo(st, disegnaAncora, tv) {
  clearTimeout(timerRicordo);
  const finale = st.finale;
  if (st.fase !== "fine" || !finale) return false;
  const trascorso = Math.max(0, colleg.ora() - finale.inizio);
  const indice = Math.floor(trascorso / finale.durata), m = finale.momenti[indice];
  if (!m) return false;
  const nome = esc(nomeDi(st, m.id));
  const scena = {
    coro: ["Una mente sola", "In " + m.quanti + " avete scritto la stessa parola.", "«" + esc(m.parola) + "»"],
    solista: ["Fuori dal coro", "Tutti «" + esc(m.comune) + "». E " + nome + "?", "«" + esc(m.parola) + "»"],
    impostore: ["Sotto copertura", "L’impostore l’ha fatta franca.", nome],
    rimonta: ["Cambio al vertice", "Dal " + m.posto + "° posto in testa in un solo round.", nome],
    soffio: ["A un soffio", nome + " ha sfiorato la soluzione.", String(m.pct).replace(".", ",") + "%"],
    lampo: ["Colpo di fulmine", "Soluzione al primo tentativo!", nome],
  }[m.tipo];
  if (!scena) return false;
  sfondo("lanterne");
  const salta = tv || st.io?.capo;
  const volto = m.id ? '<img src="' + imgAv(avDi(st, m.id)) + '" alt="">' : "✦";
  disegna('<div class="' + (tv ? 'tv' : 'tel') + ' ricordi"><section class="ricordo ' + m.tipo + '" role="status" aria-atomic="true">' +
    '<div class="tag">Momenti della serata · ' + (indice + 1) + '/' + finale.momenti.length + ' · Round ' + m.round + '</div>' +
    '<div class="orbita-ricordo" aria-hidden="true">' + volto + '</div><h1 class="s">' + scena[0] + '</h1><p>' + scena[1] +
    '</p><strong>' + scena[2] + '</strong></section>' +
    (salta ? '<button id="salta-ricordi" class="btn chiaro" data-az="podio">Vai al podio ›</button>' : '') + '</div>');
  timerRicordo = setTimeout(disegnaAncora, finale.durata - trascorso % finale.durata + 10);
  return true;
}

// Il distacco e le rimonte sono ricavati soltanto dai punteggi già pubblici.
function cronaca(st) {
  const [a,b]=ordinati(st);
  if(!a||!b)return "";
  const distacco=a.punti-b.punti;
  if(!distacco)return a.punti ? "Parità in vetta" : "";
  const prima=st.giocatori.filter(g=>g.punti-g.ultimiPunti>a.punti-a.ultimiPunti).length+1;
  if(prima>1)return esc(a.nome)+" risale dal "+prima+"° posto e passa in testa!";
  return esc(b.nome)+" insegue "+esc(a.nome)+" a "+distacco+(distacco===1?" punto":" punti");
}

function disegnaTv(st) {
  if (mostraRicordo(st, () => disegnaTv(st), true)) {
    window.luciParty.aggiorna({...st, fase:"ricordi"});
    window.regiaParty.aggiorna({...st, fase:"ricordi"});
    return;
  }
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
  const url = location.origin + "/party/" + st.codice;
  const testa = (sopra) => `<div class="testa"><img class="logo" src="${LOGO}" alt=""><div class="s" style="font-size:2.3vw">Allusive Party</div>
    <div style="flex:1"></div><div class="tag">${sopra || ""}</div><div style="width:1.6vw"></div>${orologio(st)}</div>`;
  const comandi = `<div class="comandi">
    ${st.fase === "fine" ? `${st.missioni ? '<button class="btn chiaro" data-az="pagina">' + (paginaFinale ? "Podio" : "Missioni") + '</button>' : ""}<button class="btn" data-az="rivincita">Rivincita</button><button class="btn chiaro" data-az="nuova">Nuova serata</button>`
      : st.fase === "attesa" ? `<button class="btn" data-az="avvia" ${st.giocatori.length < 2 || window.astaParty.occorrono(st) ? "disabled" : ""}>Via!</button>` : window.astaParty.attiva(st) ? "" : `<button class="btn chiaro" data-az="avanti">Avanti ⏭</button>`}
    <button class="btn chiaro" data-az="schermo">⛶</button></div>`;
  let corpo = "";
  const R = st.round;
  if (st.fase === "attesa") {
    const posti = st.giocatori.map((g, i) => {
      const lato = st.serata.id === "asta" ? ["Sole", "Luna"][i % 2] + " · " : "";
      const stato = !g.online ? "non collegato" : g.capo ? "capo" : "pronto ✓";
      return `<div class="pan carta entra"><img class="av" src="${imgAv(g.avatar)}" alt=""><div><div style="font-weight:700;font-size:1.6vw">${g.capo ? "👑 " : ""}${esc(g.nome)}</div>
        <div class="${!g.online ? "smo" : g.capo ? "oro" : "cia"}" style="font-size:1vw">${lato}${stato}</div></div></div>`;
    }).join("");
    const liberi = Math.max(0, Math.min(10, Math.max(6, st.giocatori.length + 1)) - st.giocatori.length);
    corpo = `<div class="corpo">
      <div class="pan" style="width:32vw;padding:1.8vw;text-align:center">
        <div class="tag">Inquadra con il telefono</div><div class="qr">${qrSvg(url)}</div>
        <div class="smo">oppure vai su <b class="oro">${esc(location.host)}/party</b></div>
        <div class="tag" style="margin-top:1vw">Codice</div><div class="codice">${st.codice}</div>
        <div class="smo" style="font-size:1vw;margin-top:.6vw">Niente app e niente account: basta il browser.</div></div>
      <div style="flex:1;min-width:0">
        <div class="s" style="font-size:3.2vw">${window.astaParty.occorrono(st) ? "Due telefoni per squadra" : st.giocatori.length ? "Chi c'è stasera" : "Aspetto i giocatori…"}</div>
        <div class="griglia">${posti}${'<div class="pan carta" style="border-style:dashed;opacity:.5"><div class="av" style="display:flex;align-items:center;justify-content:center;font-size:2vw">+</div><div class="smo">posto libero</div></div>'.repeat(liberi)}</div>
        <div class="pan selezione">${catalogo(st)}</div>
      </div></div>`;
  } else if (st.fase === "presenta") {
    corpo = `<div class="corpo" style="flex-direction:column;align-items:center;justify-content:center;text-align:center">
      <div class="tag entra">Round ${(st.numeroRound ?? st.indice + 1)} di ${st.totale}</div>
      <div class="s titolone entra">${esc(R.titolo)}</div>
      <div class="pan entra" style="padding:1.4vw 2vw;max-width:62vw;font-size:2vw;line-height:1.4;margin-top:1.4vw">${esc(R.testo)}</div></div>`;
  } else if (st.fase === "classifica") {
    corpo = `<div class="corpo" style="flex-direction:column"><div class="s" style="font-size:4vw">Classifica</div>
      <div style="display:flex;flex-direction:column;gap:.8vw;margin-top:1vw;max-width:70vw">${ordinati(st).map((g, i) => `<div class="pan carta entra" style="animation-delay:${i * 80}ms">
        <div class="s oro" style="font-size:2.4vw;width:4vw">${medaglia(g.posto - 1)}</div><img class="av" src="${imgAv(g.avatar)}" alt="">
        <div style="flex:1;font-size:1.9vw;font-weight:700">${esc(g.nome)}${risalita(st,g.id)}</div>
        <div class="cia" style="font-size:1.6vw;margin-right:1.4vw">${g.ultimiPunti ? "+" + g.ultimiPunti : ""}</div>
        <div class="s oro" style="font-size:2.4vw">${g.punti}</div></div>`).join("")}</div>
      <div class="cronaca">${cronaca(st)}</div>
      <div class="smo">${(st.numeroRound ?? st.indice + 1)<st.totale ? "Tra poco · "+esc(st.serata.round[st.indice+1]||"Prossima prova") : "Tutti al podio!"}</div></div>`;
  } else if (st.fase === "fine") {
    corpo = st.squadreAsta ? window.astaParty.vista(st, null, esc) : palco(st);
  } else {
    corpo = tvRound(st);
  }
  if (paginaFinale && st.missioni) corpo = `<div class="corpo epilogo"><div class="s">Le missioni segrete</div>${carteFinali(st)}</div>`;
  disegna(`<div class="tv fase-${st.fase} tipo-${R?.tipo || "sala"}">${st.round && st.totale && st.fase!=="fine" ? `<div class="percorso-tv" aria-hidden="true" style="--coperto:${(st.numeroRound ?? st.indice+1)*100/st.totale}%"></div>`:""}${testa(st.fase === "attesa" ? "Serata " + st.codice : st.round ? "Round " + (st.numeroRound ?? st.indice + 1) + " di " + st.totale + " · " + esc(st.round.titolo) : "")}${corpo}${comandi}</div>`);
  animaPalco(debutto);
  window.luciParty.aggiorna(st);
  window.regiaParty.aggiorna(st);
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
  // gli indizi non hanno un limite di parole: quando sono lunghi il carattere si stringe e restano tutti sullo schermo
  const grandezzaIndizi = (lista) => { const n = lista.join("").length; return n > 900 ? ";font-size:1.45vw" : n > 600 ? ";font-size:1.75vw" : n > 330 ? ";font-size:2.2vw" : ""; };
  if (R.tipo === "indovina") {
    if (svela) {
      const ultimi = new Map(st.giocatori.map(g => [g.id, g.ultimiPunti]));
      const v = [...R.vicinanza].sort((a,b) => ultimi.get(b.id) - ultimi.get(a.id));
      const premio = x => ultimi.get(x.id) ? medaglia(v.filter(y => ultimi.get(y.id) > ultimi.get(x.id)).length) : "–";
      return `<div class="corpo" style="flex-direction:column"><div class="tag">La parola era</div><div class="s oro titolone entra">${esc(R.soluzione).toUpperCase()}</div>
        <div class="pan esiti-indovina${v.length > 6 ? " due-colonne" : ""}">${v.map(x => `<div>${premio(x)} <b>${esc(nomeDi(st, x.id))}</b> · ${x.trovata ? '<span class="cia">trovata!</span>' : x.parola ? "«" + esc(x.parola) + "» · " + pct(x.pct) : "nessuna parola"} ${punti(x.id)}</div>`).join("")}</div></div>`;
    }
    const v = [...R.vicinanza].sort((a, b) => (b.trovata - a.trovata) || ((b.pct ?? -1) - (a.pct ?? -1)));
    return `<div class="corpo"><div style="flex:1"><div class="s" style="font-size:3vw">Trova la parola segreta</div>
      <div class="pan indizi" style="margin-top:1.2vw${grandezzaIndizi(R.indizi)}">${R.indizi.map((x, i) => `<div class="entra">${i + 1}. ${esc(x)}</div>`).join("")}</div>
      <div class="smo" style="margin-top:1.2vw">✍️ Scrivete dal telefono. Le parole restano <b class="oro">segrete</b>: qui si vede solo quanto siete vicini.</div></div>
      <div style="width:30vw;display:flex;flex-direction:column;gap:.8vw"><div class="tag">Chi è più vicino</div>${v.map((x) => `<div class="pan carta">
        <img class="av" style="width:3.4vw;height:3.4vw" src="${imgAv(avDi(st, x.id))}" alt=""><div style="flex:1"><div style="font-weight:700">${esc(nomeDi(st, x.id))}</div>
        ${x.trovata ? '<div class="cia">✓ trovata!</div>' : x.pct != null ? `<div class="barra" style="width:${Math.max(4, x.pct)}%"></div>` : '<div class="smo pulsa" style="font-size:1vw">sta pensando…</div>'}</div>
        <div class="s oro" style="font-size:1.9vw">${x.trovata ? "🏁" : (x.pct >= 80 ? "🔥 " : "") + pct(x.pct)}</div></div>`).join("")}</div></div>`;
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
      ${svela ? `<div class="s oro" style="font-size:1.8vw">${R.conta?.[x.id] ? "✋ " + R.conta[x.id] : ""}</div>` : `<div class="${R.votato.find((y) => y.id === x.id)?.fatto ? "cia" : "smo"}">${R.votato.find((y) => y.id === x.id)?.fatto ? "ha votato ✓" : ""}</div>`}</div>`).join("")}</div>`;
    if (st.fase === "vota") return `<div class="corpo" style="flex-direction:column"><div class="s" style="font-size:3.4vw">Chi è l'impostore? Votate dal telefono</div>${lista}</div>`;
    if (st.fase === "ultima") return `<div class="corpo" style="flex-direction:column;align-items:center;text-align:center;justify-content:center">
      <div class="s titolone">Preso! È ${esc(nomeDi(st, R.impostore))}</div><div class="pan" style="padding:1.4vw 2vw;font-size:2vw;margin-top:1vw">Ultima possibilità: se indovina la parola, si salva!</div></div>`;
    return `<div class="corpo" style="flex-direction:column"><div class="s" style="font-size:3.4vw">${R.senzaVerdetto ? "Bluff non assegnato" : R.preso ? "Scoperto" : "L'ha fatta franca"}: era ${esc(nomeDi(st, R.impostore))}! ${punti(R.impostore)}</div>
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
        ${svela ? `<div class="s oro" style="font-size:1.9vw">${x.voti ? "✋ " + x.voti : ""} ${punti(x.id)}</div>` : ""}</div>`).join("")}</div></div>`;
  }
  if (R.tipo === "momento") {
    const testo = R.scelta != null ? R.opzioni[R.scelta] : null;
    if (testo != null && (svela || !R.sceglie)) return `<div class="corpo" style="flex-direction:column;align-items:center;justify-content:center;text-align:center">
      <div class="tag rosa">🎲 ${esc(R.titolo)}</div><div class="s entra" style="font-size:4.6vw;max-width:80vw">${esc(testo)}</div></div>`;
    return `<div class="corpo" style="flex-direction:column;align-items:center;justify-content:center;text-align:center">
      <div class="tag rosa">🎲 ${esc(R.titolo)}</div><div class="s" style="font-size:3.6vw">${esc(nomeDi(st, R.sceglie))} sta scegliendo…</div>
      <div class="pan" style="padding:1.4vw 2vw;margin-top:1vw;font-size:2vw;line-height:1.6;text-align:left">${R.opzioni.map((t, i) => `<div>${"ABCDEF"[i]} · ${esc(t)}</div>`).join("")}</div>
      <div class="smo" style="margin-top:1vw">Sfide leggere: si possono sempre saltare.</div></div>`;
  }
  return `<div class="corpo"><div class="s">…</div></div>`;
}

// ------------------------------------------------------------ TELEFONO
function telefono(codice) {
  const chiave = "party-g-" + codice;
  let aperta = false;
  let io = leggi(chiave), ultimo = null, avatar = io?.avatar || AVATAR[Math.floor(Math.random() * AVATAR.length)], errore = "", nonTrovata = null;
  colleg = new Collegamento(codice, () => io ? { ruolo: "tel", id: io.id, chiave: io.chiave } : { ruolo: "spettatore" }, (st, err) => {
    if (!st) { nonTrovata = err; return disegnaTel(); }
    if (st.fase !== ultimo?.fase || st.indice !== ultimo?.indice) aperta = false;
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
    if (az === "carta") { aperta = !aperta; return disegnaTel(); }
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
      if (r.id) { io = { id: r.id, chiave: r.chiave, avatar }; scrivi(chiave, io); scrivi("party-nome", nome); colleg.manda({ t: "ciao" }); }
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
      if (!r.errore) { const attuale = document.getElementById("testo"); if (attuale?.value.trim() === testo) attuale.value = ""; if (r.pct != null) navigator.vibrate?.(r.esatta ? [60, 40, 60] : 20); }
      return mostraErrore(r);
    }
    if (az === "ruolo") { const k = ultimo?.indice; if (ruoloVisto.has(k)) ruoloVisto.delete(k); else ruoloVisto.add(k); return disegnaTel(); }
    if (az === "voto") return mostraErrore(await colleg.manda({ t: "voto", voto: b.dataset.id }));
    if (az === "scelta") return mostraErrore(await colleg.manda({ t: "scelta", scelta: +b.dataset.i }));
    if (az === "condividi") {
      const testo = b.dataset.testo;
      if (navigator.share) navigator.share({ title: "Allusive Party", text: testo, url: location.origin + "/party/" }).catch(() => {});
      else { navigator.clipboard?.writeText(testo + " " + location.origin + "/party/"); b.textContent = "Copiato ✓"; }
      return;
    }
    if (az === "esci") { if (confirm("Vuoi uscire dalla serata?")) { await colleg.manda({ t: "esci" }); localStorage.removeItem(chiave); location.href = "/party/"; } return; }
    const extra = {}; if (b.dataset.id) extra.id = b.dataset.id; if (b.dataset.acceso) extra.acceso = b.dataset.acceso === "1";
    mostraErrore(await colleg.manda({ t: az, ...extra }));
  });
  document.addEventListener("keydown", (e) => { if (e.key === "Enter" && e.target.id === "testo") document.querySelector('[data-az="manda"]')?.click(); });

  function disegnaTel() {
    const st = ultimo;
    if (nonTrovata) return disegna(`<div class="tel"><div class="s" style="font-size:24px">Serata non trovata</div><p class="smo">${esc(nonTrovata)}</p><a class="btn" href="/party/">Torna indietro</a></div>`);
    if (!st) return disegna(`<div class="tel"><p class="smo pulsa">Mi collego alla serata ${esc(codice)}…</p></div>`);
    sfondo(SFONDI[tipoSfondo(st)] || "lanterne");
    const me = st.io;
    const err = `<div class="errore">${esc(errore)}</div>`;
    const testa = me ? `<div class="testa"><img class="av" style="width:44px;height:44px" src="${imgAv(avDi(st, me.id))}" alt="">
      <div style="flex:1"><div style="font-weight:700">${esc(me.nome)}${me.capo ? " 👑" : ""}</div><div class="tag" style="font-size:11px">${st.round ? "Round " + (st.numeroRound ?? st.indice + 1) + " · " + esc(st.round.titolo) : "Serata " + st.codice}</div></div>
      ${st.fase !== "attesa" && st.fase !== "fine" ? orologio(st) : ""}</div>` : "";
    const capoAvanti = me?.capo && !window.astaParty.attiva(st) && !["attesa", "fine"].includes(st.fase) ? `<button class="btn chiaro" data-az="avanti" style="margin-top:auto">Avanti ⏭ (sei il capo)</button>` : "";
    if (!me) {
      if (st.fase !== "attesa") return disegna(`<div class="tel"><div class="s" style="font-size:24px">La serata è già cominciata</div><p class="smo">Aspetta la prossima, oppure chiedi al capo una rivincita.</p></div>`);
      const presi = new Set(st.giocatori.map((g) => g.avatar));
      return disegna(`<div class="tel entra"><div class="testa"><img class="logo" src="${LOGO}" alt=""><div class="s" style="font-size:24px">Allusive Party</div></div>
        <div class="smo" style="font-size:14px">Serata ${esc(st.codice)} · dal browser, senza app</div>
        <div class="tag">Il tuo nome</div><input class="campo" id="nome" maxlength="16" autocomplete="nickname" placeholder="Come ti chiamano?" value="${esc(leggi("party-nome") || "")}">
        <div class="tag">Il tuo personaggio</div>
        <div class="avatari">${AVATAR.map((a) => `<img src="${imgAv(a)}" alt="${a}" data-az="avatar" data-id="${a}" class="${a === avatar ? "su" : presi.has(a) ? "preso" : ""}">`).join("")}</div>
        <div class="pan" style="padding:14px;font-size:15px;line-height:1.5">📺 Guarda la TV: domande e classifica sono lì. Il telefono serve per scrivere e votare.</div>
        <button class="btn" data-az="entra">Entra nella serata</button>${err}</div>`);
    }
    if (mostraRicordo(st, disegnaTel, false)) return;
    let corpo = "";
    const R = st.round;
    if (st.fase === "attesa") {
      corpo = me.capo ? `<div class="s" style="font-size:26px">Sei il capo della serata 👑</div>
        ${catalogo(st)}
        <details class="scaletta"><summary>Scaletta · ${st.serata.round.length} round</summary>
          <ol>${st.serata.round.map(x=>'<li>'+esc(x)+'</li>').join("")}</ol></details>
        <p class="smo">${st.giocatori.length === 1 ? "Per ora ci sei solo tu." : st.giocatori.length + " giocatori dentro."}</p>
        <button class="btn" data-az="avvia" ${st.giocatori.length < 2 || window.astaParty.occorrono(st) ? "disabled" : ""}>${window.astaParty.occorrono(st) ? "Servono due telefoni collegati per squadra" : st.giocatori.length < 2 ? "Aspetta almeno un altro giocatore" : "Via!"}</button>`
        : `<div class="s" style="font-size:26px">Sei dentro! 🎉</div><p class="smo">Guarda la TV. Si comincia quando ${esc(st.giocatori.find((g) => g.capo)?.nome || "il capo")} preme «Via!».</p>`;
      corpo = invitoSchermo() + corpo;
    } else if (st.fase === "presenta") {
      corpo = `<div class="tag">Round ${(st.numeroRound ?? st.indice + 1)} di ${st.totale}</div><div class="s grande">${esc(R.titolo)}</div><p style="line-height:1.5">${esc(R.testo)}</p><p class="smo">📺 Guarda la TV…</p>`;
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
        <p>Sei <b class="oro">${posizione}</b>${risalita(st,me.id)} con <b class="oro">${g?.punti ?? 0}</b> punti.</p><p class="smo">${st.fase === "classifica" && st.prossimoTitolo ? "Tra poco · " + esc(st.prossimoTitolo) : "📺 Guarda la TV…"}</p>${telSvela(st, me)}`;
    } else if (st.fase === "fine") {
      const o = ordinati(st), g = o.find(x => x.id === me.id);
      const miei = (st.titoli || []).filter(t => t.id === me.id);
      const pari = g && condiviso(o,g) ? " a pari merito" : "";
      const titolo = !g ? "Classifica" : g.posto === 1 ? "Hai vinto" + pari + "! 🏆" : "Sei " + g.posto + "°" + pari;
      const podio = o.filter(x => x.posto <= 3).map(x => medaglia(x.posto - 1) + " " + x.nome).join(" ");
      const esito = !g ? "" : (g.posto === 1 ? "ho vinto la serata" : g.posto + "° su " + o.length) + pari + " con " + g.punti + " punti! ";
      const testo = "Allusive Party: " + esito + "🏆 " + podio;
      corpo = `<div class="tag">Fine serata</div><div class="s grande">${titolo}</div>
        <div class="pan" style="padding:14px;line-height:1.7">${o.map(x => `<div>${medaglia(x.posto - 1)} ${esc(x.nome)} · ${x.punti}</div>`).join("")}</div>
        ${miei.map((t) => `<div class="pan" style="padding:12px"><b>${esc(t.nome)}${t.pari ? " · a pari merito" : ""}</b> · ${esc(t.testo)}</div>`).join("")}
        ${st.missioni ? `<details><summary>Rivela le missioni segrete</summary>${carteFinali(st)}</details>` : ""}
        <button class="btn" data-az="condividi" data-testo="${esc(testo)}">Condividi il riepilogo</button>
        ${me.capo ? `<button class="btn chiaro" data-az="rivincita">Rivincita con gli stessi giocatori</button>` : `<p class="smo">Il capo può lanciare la rivincita.</p>`}`;
    } else corpo = telRound(st, me);
    const m = me?.missione;
    const carta = !m ? "" : `<div class="segreto"><button class="chip" data-az="carta" aria-expanded="${aperta}">${aperta ? "Nascondi" : "✧ Missione segreta"}${m.fatta ? " ✓" : ""}</button>
      ${aperta ? `<div class="pan"><b class="oro">${m.traditore ? "Sei il traditore" : "Solo per te"}</b><p>${esc(m.testo)}</p>
      <button class="chip" data-az="missione">${m.fatta ? "Annulla conferma" : "Missione compiuta"}</button></div>` : ""}</div>`;
    disegna(`<div class="tel fase-${st.fase} tipo-${R?.tipo || "sala"}">${testa}${carta}${corpo}${err}${capoAvanti}<button class="chip" data-az="esci" style="align-self:center;opacity:.6;font-size:13px;margin-top:${capoAvanti ? "4px" : "auto"}">Esci dalla serata</button></div>`);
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
  if (R.tipo === "impostore") return `<div class="pan" style="padding:12px">${R.senzaVerdetto?"Bluff non assegnato. ":""}L'impostore era <b class="oro">${esc(nomeDi(st, R.impostore))}</b> · parola: <b>${esc(R.parola)}</b></div>`;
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
    if (R.trovata) return `<div class="s grande">L'hai trovata! 🏁</div><p>Era <b class="oro">${esc(R.miei?.find((t) => t.pct >= 100)?.parola || "")}</b>. Aspetta gli altri…</p>`;
    return `<div class="s" style="font-size:28px">La tua parola</div><div class="smo" style="font-size:14px">${R.tentativiRimasti===0?"Tentativi finiti · segui la TV":R.tentativiRimasti>0?(R.tentativiRimasti===1?"Ultimo tentativo":R.tentativiRimasti+" tentativi rimasti"):"Gli indizi sono sulla TV 📺"}</div>${R.tentativiRimasti===0?"":inviaBox("Scrivi una parola…")}
      <div class="tag" style="margin-top:6px">I tuoi tentativi (solo tu li vedi)</div>
      <div style="font-size:18px;line-height:1.8">${(R.miei || []).map((t) => `«${esc(t.parola)}» · <span class="${t.pct >= 70 ? "oro" : ""}">${pct(t.pct)}</span>`).join("<br>") || '<span class="smo">Nessuno ancora</span>'}</div>`;
  }
  if (R.tipo === "telepatia") return `<div class="tag">Telepatia</div><div class="pan" style="padding:16px;text-align:center"><div class="s" style="font-size:26px">${esc(R.tema)}</div></div>
    ${R.mia ? `<p>Hai scritto <b class="oro">«${esc(R.mia)}»</b>. Puoi ancora cambiarla.</p>` : `<p class="smo">La prima parola che ti viene in mente. Gli altri non la vedono.</p>`}${inviaBox("La prima parola…")}`;
  if (R.tipo === "impostore") {
    const carta = `<button class="pan scelta" data-az="ruolo" style="flex-direction:column;justify-content:center;min-height:110px">
      <div class="tag">Il tuo ruolo · tocca per vedere</div><div class="segreto${nasc} s oro" style="font-size:34px;text-align:center">${R.ruolo === "impostore" ? "Sei l'impostore! 🎭" : esc(R.parola).toUpperCase()}</div>
      <div class="segreto${nasc} smo" style="font-size:12px">${R.ruolo === "impostore" ? "Non conosci la parola: ascolta gli altri e fingi." : "Non farti scoprire dall'impostore. Copri lo schermo 🙈"}</div></button>`;
    if (st.fase === "gioco") return carta + (R.mia ? `<p>Hai scritto <b class="oro">«${esc(R.mia)}»</b>. Puoi cambiarla.</p>` : `<p class="smo">Scrivi un'associazione con la parola (non la parola!).</p>`) + inviaBox("Un'associazione…", 30);
    if (st.fase === "vota") return `<div class="s" style="font-size:26px">Chi finge?</div><p class="smo" style="font-size:14px">Vota in segreto.</p>
      ${R.associazioni.filter((x) => x.id !== me.id).map((x) => `<button class="pan scelta ${R.mioVoto === x.id ? "su" : ""}" data-az="voto" data-id="${esc(x.id)}">
        <img class="av" style="width:40px;height:40px" src="${imgAv(avDi(st, x.id))}" alt=""><div style="flex:1">${esc(nomeDi(st, x.id))} · «${esc(x.testo ?? "…")}»</div>${R.mioVoto === x.id ? "✋" : ""}</button>`).join("")}`;
    if (st.fase === "ultima") return R.ruolo === "impostore"
      ? `<div class="s" style="font-size:26px">Ti hanno scoperto!</div><p>Ultima possibilità: indovina la parola per salvarti.</p>${inviaBox("La parola segreta…")}`
      : `<div class="s" style="font-size:26px">Preso!</div><p class="smo">L'impostore prova a indovinare la parola…</p>`;
  }
  if (R.tipo === "scrivi_vota") {
    if (st.fase === "gioco") return `<div class="pan" style="padding:16px"><div class="s" style="font-size:24px">${esc(R.spunto)}</div></div>
      ${R.mia ? `<p>Hai scritto <b class="oro">«${esc(R.mia)}»</b>. Puoi cambiarla.</p>` : ""}${inviaBox("La tua risposta…", 60)}`;
    if (st.fase === "vota") return `<div class="s" style="font-size:24px">Vota la migliore</div><p class="smo" style="font-size:14px">Non puoi votare la tua.</p>
      ${(R.risposte || []).filter((x) => x.id !== me.id).map((x) => `<button class="pan scelta ${R.mioVoto === x.id ? "su" : ""}" data-az="voto" data-id="${esc(x.id)}"><div style="flex:1">«${esc(x.testo)}»</div>${R.mioVoto === x.id ? "✋" : ""}</button>`).join("")}`;
  }
  if (R.tipo === "momento") {
    if (st.fase === "scelta" && R.sceglie === me.id) return `<div class="s" style="font-size:26px">Scegli tu! 🎲</div>
      ${R.opzioni.map((t, i) => `<button class="pan scelta" data-az="scelta" data-i="${i}"><b class="oro">${"ABCDEF"[i]}</b><div style="flex:1">${esc(t)}</div></button>`).join("")}`;
    return `<div class="s" style="font-size:24px">🎲 ${esc(R.titolo)}</div><p class="smo">${R.sceglie && R.scelta == null ? esc(nomeDi(st, R.sceglie)) + " sta scegliendo…" : "📺 Guarda la TV"}</p>`;
  }
  return `<p class="smo">📺 Guarda la TV</p>`;
}

// ------------------------------------------------------------ partenza
const m = location.pathname.match(/\/party\/(\d{5})\/?$/) || (location.search.match(/[?&]c=(\d{5})/) || null);
if (m) telefono(m[1]);
else if (/\/party\/tv\/?$/.test(location.pathname)) tv();
else home();
})();
