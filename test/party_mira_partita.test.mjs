import test from "node:test";
import assert from "node:assert/strict";
import { partita } from "../strumenti/web/mira_partita.mjs";

for (const serata of ["spettacolo", "asta", "classica"]) {
  test("Regia offline · timer, sale e telefoni riproducibili · " + serata, async () => {
    const scene = await partita(serata);
    assert.deepEqual(scene, await partita(serata));
    assert.deepEqual(scene.slice(0, 5).map(x => x.tv.giocatori.length), [0, 1, 2, 3, 4]);
    for (const minuti of [30, 60, 90]) assert.ok(scene[0].tv.serate.some(s => s.id === "maratona" + minuti));
    let prima = 0;
    for (const { tv, tel, etichetta, ms } of scene) {
      assert.ok(etichetta && ms > 0);
      assert.ok(tv.ora >= prima, etichetta);
      prima = tv.ora + ms;
      if (tv.scadenza) assert.ok(prima < tv.scadenza, etichetta);
      assert.equal(tv.ora, tel.ora);
      assert.equal(tv.fase, tel.fase);
      assert.equal(tv.io, undefined);
      if (tel.giocatori.length) assert.ok(tel.giocatori.some(g => g.id === tel.io.id));
      assert.equal(JSON.stringify({ tv, tel }).includes('"chiave":'), false);
      if (tv.fase !== "fine") assert.equal(tv.missioni, undefined);
      if (tv.fase === "presenta") assert.ok(ms >= 4500);
    }
    assert.equal(scene.at(-1).tv.fase, "fine");
  });
}

test("La notte dei talenti · dieci round, foglio dal vivo, podio e missioni", async () => {
  const film = await partita();
  const esiti = film.filter(f => f.tv.fase === "svela");
  assert.equal(esiti.length, 10);
  assert.equal(new Set(esiti.map(f => f.tv.round.tipo)).size, 10);
  const gioco = tipo => film.filter(f => f.tv.fase === "gioco" && f.tv.round.tipo === tipo);
  const mimo = gioco("mimo")[0];
  assert.equal(mimo.tv.round.spunto, undefined);
  assert.equal(mimo.tel.round.spunto, "giocoliere");
  const disegno = gioco("disegno");
  assert.equal(disegno[0].tv.round.tratti.length, 0);
  assert.ok(disegno.at(-1).tv.round.tratti.length > 10);
  for (const f of disegno) {
    assert.equal(f.tv.round.parola, undefined);
    assert.equal(f.tel.round.parola, f.tel.io.id === f.tel.round.artista ? "corona" : undefined);
  }
  const parola = gioco("indovina");
  assert.deepEqual(parola.slice(0, 3).map(f => f.tv.round.indizi.length), [1, 2, 3]);
  assert.ok(parola.every(f => !f.tv.round.soluzione));
  assert.equal(parola.at(-1).tv.scadenza - parola.at(-1).tv.ora, 5000);
  const primo = f => f.tv.giocatori.find(g => g.posto === 1).nome;
  assert.notEqual(primo(esiti.at(-2)), primo(esiti.at(-1)));
  assert.equal(primo(film.at(-1)), "Andrei");
  const ricordi = film.filter(f => f.tv.finale);
  assert.ok(ricordi.length >= 2);
  assert.equal(ricordi.length, ricordi[0].tv.finale.momenti.length);
  const podio = film.at(-2);
  assert.ok(podio.ms >= 11000 && podio.tv.titoli.length);
  assert.equal(film.at(-1).tv.missioni.length, 4);
  assert.ok(film.at(-1).tv.missioni.some(m => m.fatta));
});

test("L’asta · tre aste con capitani, portavoce e vittoria sulla risposta sbagliata", async () => {
  const film = await partita("asta");
  for (const { tv, tel } of film) {
    if (!["scelta","gioco","ultima"].includes(tv.fase)) continue;
    assert.equal(tv.round.parola, undefined);
    if (tv.fase === "ultima") {
      assert.equal(tel.round.parola, undefined);
      assert.equal(tel.io.id, tel.round.portavoce[tel.round.banco]);
    } else {
      assert.ok(tel.round.parola);
      assert.ok(tel.round.capitani.includes(tel.io.id));
    }
  }
  const esiti = film.filter(f => f.tv.fase === "svela");
  assert.deepEqual(esiti.map(f => f.tv.round.vince), [0, 1, 0]);
  assert.notEqual(esiti[2].tv.round.risposta, esiti[2].tv.round.parola);
  assert.deepEqual(film.at(-1).tv.squadreAsta.map(s => s.punti), [200, 100]);
});

test("Serata classica · ruolo privato, riscatto, titoli anonimi e sfida in salotto", async () => {
  const film = await partita("classica");
  const scena = (tipo, fase) => film.filter(f => f.tv.round?.tipo === tipo && f.tv.fase === fase);
  const [ignaro, complice] = scena("impostore", "gioco");
  assert.equal(ignaro.tv.round.parola, undefined);
  assert.equal(ignaro.tel.round.ruolo, "impostore");
  assert.equal(ignaro.tel.round.parola, undefined);
  assert.equal(complice.tel.round.parola, "faro");
  assert.equal(scena("impostore", "ultima")[0].tv.round.parola, undefined);
  assert.equal(scena("impostore", "svela")[0].tv.round.ultima.giusta, true);
  assert.equal(scena("momento", "svela")[0].tv.round.scelta, 0);
  const anonime = scena("scrivi_vota", "vota")[0].tv.round.risposte;
  assert.equal(anonime.length, 4);
  assert.ok(anonime.every(r => !r.nome && !Object.hasOwn(r, "voti")));
  assert.equal(scena("scrivi_vota", "svela")[0].tv.round.risposte[0].voti, 3);
});
