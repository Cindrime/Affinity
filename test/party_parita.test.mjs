import test from "node:test";
import assert from "node:assert/strict";
import formati from "../party/formati.json" with { type: "json" };
import * as M from "../eco/party_motore.js";

function sala(n, serata = "classica") {
  const s = M.nuovaStanza({ codice: "12345", formati, ora: 1 });
  s.serata = serata;
  for (let i = 0; i < n; i++) M.entra(s, { id: "g" + i, nome: "Demo" + i, chiave: "k" + i, ora: 1 });
  return s;
}

const servizi = {
  async enigma() { return { id: "uno", parola: "luna", forme: ["luna"], indizi: ["notte"] }; },
  async valuta() { return { pct: 100, esatta: true }; },
};

test("Party • stessa posizione a pari punti in TV e su tutti i telefoni, anche con due bronzi", () => {
  const s = sala(6);
  s.giocatori.forEach((g, i) => { g.punti = [25, 50, 25, 10, 50, 100][i]; });
  s.giocatori[5].uscito = true;
  for (const fase of ["classifica", "fine"]) {
    s.fase = fase;
    for (const chi of [null, ...s.giocatori.slice(0, 5)]) {
      const vista = M.vista(s, chi, formati, 1);
      assert.deepEqual(vista.giocatori.map(g => g.posto), [3, 1, 3, 5, 1]);
    }
  }
});

test("Party • dieci pari, premi ex aequo con il proprio testo e nessun titolo a zero", () => {
  const s = sala(10);
  s.fase = "fine";
  assert.deepEqual(M.titoli(s, formati), []);
  s.giocatori.forEach((g, i) => Object.assign(g.stat, {
    migliorePct: 90, miglioreParola: "parola" + i, gemella: 2, trovate: i === 9 ? 2 : 1,
  }));
  const tv = M.vista(s, null, formati, 1);
  assert.deepEqual(tv.giocatori.map(g => g.posto), Array(10).fill(1));
  assert.equal(tv.titoli.length, 21);
  for (const g of s.giocatori) {
    const miei = tv.titoli.filter(t => t.id === g.id && t.pari);
    assert.equal(miei.length, 2);
    assert.ok(miei.some(t => t.testo.includes(g.stat.miglioreParola)));
    assert.ok(miei.some(t => t.nome === "Mente gemella"));
  }
  assert.deepEqual(tv.titoli.filter(t => !t.pari).map(t => t.id), ["g9"]);
});

test("Party • staccare giocatori prima a pari merito non conta come rimonta", async () => {
  for (const prima of [[0, 0, 0], [1, 0, 0], [1, 1, 0]]) {
    const s = sala(3);
    const ctx = { formati, ora: 1, rnd: () => 0.3, servizi };
    await M.avvia(s, ctx);
    await M.avanti(s, ctx);
    s.giocatori.forEach((g, i) => { g.punti = prima[i]; });
    await M.azione(s, "g2", { testo: "luna" }, ctx);
    if (s.fase === "gioco") await M.avanti(s, ctx);
    assert.equal(s.fase, "svela");
    assert.equal(s.giocatori[2].stat.rimonta || 0, prima[0] + prima[1]);
  }
});

test("Party • la stima del catalogo segue round, opzioni e turni di Storia", () => {
  const leggi = s => {
    const tv = M.vista(s, null, formati, 1);
    const tel = M.vista(s, s.giocatori[0], formati, 1);
    assert.equal(tel.serate.find(x => x.id === s.serata).durata, tv.serata.durata);
    return [tv.serata.round.length, tv.serata.durata];
  };
  const s = sala(2, "giallo");
  assert.deepEqual(leggi(s), [4, "circa 5 minuti"]);
  M.entra(s, { id: "g2", nome: "Demo2", chiave: "k2", ora: 2 });
  assert.deepEqual(leggi(s), [7, "circa 11 minuti"]);
  s.opzioni.sfide = false;
  assert.deepEqual(leggi(s), [6, "circa 10 minuti"]);
  assert.deepEqual(leggi(sala(4, "spettacolo")), [10, "circa 14 minuti"]);
  assert.deepEqual(leggi(sala(10, "spettacolo")), [10, "circa 16 minuti"]);
});

// Esegue i due ingressi reali della pagina con messaggi locali e senza rete.
test("Party • dieci ori in TV, un unico premio collettivo e riepilogo personale condivisibile", async () => {
  const { runInNewContext } = await import("node:vm");
  const { readFile } = await import("node:fs/promises");
  const sorgente = await readFile(new URL("../party/party.js", import.meta.url), "utf8");
  const asta = await readFile(new URL("../party/asta.js", import.meta.url), "utf8");
  const s = sala(10);
  s.fase = "fine";
  for (const g of s.giocatori) { g.punti = 100; g.stat.trovate = 1; }
  function pagina(chi) {
    let ws;
    const app = { style: {}, querySelectorAll: () => [], querySelector: () => null };
    class WebSocket { constructor() { ws = this; } }
    const finestra = {
      WebSocket, luciParty: { aggiorna() {} }, regiaParty: { aggiorna() {} }, disegnoParty: { monta() {} },
    };
    runInNewContext(asta, { window: finestra });
    runInNewContext(sorgente, {
      window: finestra, WebSocket, document: { getElementById: () => app, addEventListener() {} },
      location: { pathname: "/party/" + (chi ? s.codice : "tv"), search: "" },
      localStorage: { getItem: () => JSON.stringify(chi || { codice: s.codice }) },
      setInterval() {}, clearInterval() {}, setTimeout() {}, clearTimeout() {},
    });
    ws.onmessage({ data: JSON.stringify({ t: "stato", stato: M.vista(s, chi, formati, 1) }) });
    return app.innerHTML;
  }
  const tv = pagina(null);
  assert.match(tv, /Parità al primo posto/);
  assert.equal(tv.match(/posto posto-1/g).length, 10);
  assert.equal(tv.match(/Il Detective/g).length, 1);
  assert.doesNotMatch(tv, /posto posto-[23]/);
  const tel = pagina(s.giocatori[9]);
  assert.match(tel, /Hai vinto a pari merito/);
  assert.match(tel, /Il Detective · a pari merito/);
  assert.equal(tel.match(/data-testo="([^"]*)"/)[1].match(/🥇/g).length, 10);
  s.fase = "attesa";
  s.serata = "asta";
  s.giocatori[0].online = false;
  assert.match(pagina(null), /Sole · non collegato/);
});
