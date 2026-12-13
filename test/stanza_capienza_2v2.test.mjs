import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("Una stanza 2 contro 2 accetta quattro giocatori e conserva il posto al reinvio", async (t) => {
  t.mock.timers.enable({ apis: ["Date"], now: Date.parse("2026-12-13T08:00:00Z") });
  const a = crea();
  const host = await a.giocatore("capostanza");
  const secondo = await a.giocatore("secondo");
  const terzo = await a.giocatore("terzo");
  const quarto = await a.giocatore("quarto");
  const quinto = await a.giocatore("quinto");
  const acc = (azione, token, corpo) => a.chiama(`/api/acc/${azione}`, { token, corpo });

  const creata = await acc("stanza-crea", host.token, { modo: "2v2", enigmi: await a.enigmi(3) });
  assert.equal(creata.status, 200);
  const { codice } = creata.j.stanza;
  assert.equal(creata.j.stanza.giocatori.length, 1);
  for (const [indice, giocatore] of [secondo, terzo, quarto].entries()) {
    const ingresso = await acc("stanza-entra", giocatore.token, { codice, lingua: "en" });
    assert.equal(ingresso.status, 200);
    assert.equal(ingresso.j.stanza.giocatori.length, indice + 2);
  }

  const piena = await acc("stanza-entra", quinto.token, { codice, lingua: "pt" });
  assert.equal(piena.status, 409);
  assert.deepEqual(Object.keys(piena.j), ["errore"]);

  const accesso = await acc("entra", undefined, { chi: quarto.nick, password: "password-lunga" });
  assert.equal(accesso.status, 200);
  assert.ok(accesso.j.token);
  assert.notEqual(accesso.j.token, quarto.token);
  const reinvio = await acc("stanza-entra", accesso.j.token, { codice, lingua: "pt" });
  assert.equal(reinvio.status, 200);
  const giocatori = reinvio.j.stanza.giocatori;
  assert.deepEqual(giocatori.map(g => [g.nick, g.squadra]), [
    [host.nick, "A"], [secondo.nick, "B"], [terzo.nick, "A"], [quarto.nick, "B"],
  ]);
  assert.deepEqual(giocatori.filter(g => g.io).map(g => g.nick), [quarto.nick]);
});
