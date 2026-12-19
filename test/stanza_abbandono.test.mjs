import test from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

async function avvia(t, modo) {
  t.mock.timers.enable({ apis: ["Date"], now: Date.parse("2026-12-13T08:00:00Z") });
  const a = crea();
  const giocatori = [];
  for (const nick of ["caposala", "secondo", "terzo", "quarto"].slice(0, modo === "2v2" ? 4 : 3)) {
    giocatori.push(await a.giocatore(nick));
  }
  const creata = await a.chiama("/api/acc/stanza-crea", {
    token: giocatori[0].token,
    corpo: { modo, enigmi: await a.enigmi(modo === "2v2" ? 3 : 5) },
  });
  assert.equal(creata.status, 200);
  const { codice } = creata.j.stanza;
  const chiama = (g, azione, dati = {}) => a.chiama("/api/acc/stanza-" + azione, {
    token: g.token, corpo: { codice, ...dati },
  });
  for (const g of giocatori.slice(1)) assert.equal((await chiama(g, "entra")).status, 200);
  assert.equal((await chiama(giocatori[0], "avvia")).status, 200);
  t.mock.timers.tick(3100);
  return { giocatori, chiama, a };
}

for (const modo of ["battaglia", "2v2"]) {
  test(modo + ": l'abbandono impedisce rientro e mosse anche con una nuova sessione", async (t) => {
    const { giocatori, chiama, a } = await avvia(t, modo);
    const [uscito, ...rimasti] = giocatori;
    const esce = await chiama(uscito, "esci");
    assert.equal(esce.status, 200);
    assert.equal(esce.j.stanza.finito, false);
    const login = await a.chiama("/api/acc/entra", {
      corpo: { chi: uscito.nick, password: "password-lunga" },
    });
    assert.equal(login.status, 200);
    assert.notEqual(login.j.token, uscito.token);
    assert.equal((await chiama(login.j, "entra")).status, 403);
    assert.equal((await chiama(login.j, "mossa", { round: 0, best: 99 })).status, 403);
    assert.equal((await chiama(uscito, "mossa", { best: 98 })).status, 403);
    for (const g of rimasti) {
      assert.equal((await chiama(g, "mossa", { best: g === rimasti[0] ? 50 : 10, arreso: true })).status, 200);
    }
    const { stanza } = (await chiama(rimasti[0], "stato")).j;
    assert.equal(stanza.round, 1);
    assert.equal(stanza.giocatori.find(g => g.nick === uscito.nick).uscito, true);
    assert.equal(stanza.esiti[0].righe.find(g => g.nick === uscito.nick).valore, 0);
    if (modo === "2v2") assert.equal(stanza.esiti[0].vince, "B");
    else assert.equal(stanza.esiti[0].righe[0].nick, rimasti[0].nick);
  });
}

test("Battaglia: chi è assente per timeout può riconnettersi e giocare", async (t) => {
  const { giocatori: [host, altro, assente], chiama } = await avvia(t, "battaglia");
  t.mock.timers.tick(25000);
  await chiama(altro, "stato");
  t.mock.timers.tick(20000);
  const prima = (await chiama(host, "stato")).j.stanza;
  assert.equal(prima.giocatori.find(g => g.nick === assente.nick).uscito, true);
  assert.equal((await chiama(assente, "entra")).status, 200);
  const dopo = (await chiama(assente, "mossa", { best: 47 })).j.stanza;
  const io = dopo.giocatori.find(g => g.io);
  assert.equal(io.uscito, false);
  assert.equal(io.best, 47);
});

test("2v2: il dettaglio conserva i decimali anche se la somma arrotondata differisce", async (t) => {
  const { giocatori, chiama } = await avvia(t, "2v2");
  for (const g of giocatori) {
    assert.equal((await chiama(g, "mossa", { best: 64.4, arreso: true })).status, 200);
  }
  const { stanza } = (await chiama(giocatori[0], "stato")).j;
  const esito = stanza.esiti[0];
  assert.equal(esito.A, 129);
  assert.equal(esito.B, 129);
  assert.equal(esito.vince, "-");
  for (const r of esito.righe) {
    assert.equal(r.valore, 64);
    assert.equal(r.contributo, 64.4);
  }
});
