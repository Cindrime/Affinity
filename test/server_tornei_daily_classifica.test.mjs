import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Torneo serale: apre alle 21 di Roma e chiude alle 21:30, anche in estate", async (t) => {
  const a = crea();
  const giocatore = await a.giocatore("orione");
  t.mock.timers.enable({ apis: ["Date"] });

  for (const inizio of ["2026-01-15T20:00:00Z", "2026-07-15T19:00:00Z"]) {
    const apertura = Date.parse(inizio);
    for (const [scarto, attivo, finito] of [
      [-60_000, false, false],
      [0, true, false],
      [29 * 60_000, true, false],
      [30 * 60_000, false, true],
    ]) {
      t.mock.timers.setTime(apertura + scarto);
      const { status, j } = await a.chiama("/api/acc/serale", { token: giocatore.token, corpo: {} });
      assert.equal(status, 200);
      assert.equal(j.attivo, attivo, inizio + " / " + scarto);
      assert.equal(j.finito, finito, inizio + " / " + scarto);
    }
  }
});

test("Daily: la data cambia alla mezzanotte di Roma, anche in estate", async (t) => {
  const a = crea();
  t.mock.timers.enable({ apis: ["Date"] });

  for (const [mezzanotte, prima, dopo] of [
    ["2026-01-15T23:00:00Z", "2026-01-15", "2026-01-16"],
    ["2026-07-15T22:00:00Z", "2026-07-15", "2026-07-16"],
  ]) {
    const soglia = Date.parse(mezzanotte);
    for (const [ora, giorno] of [[soglia - 1, prima], [soglia, dopo]]) {
      t.mock.timers.setTime(ora);
      const r = await a.R.fetch(new Request("https://x/api/daily"));
      assert.equal(r.status, 200);
      assert.equal((await r.json()).giorno, giorno);
    }
  }
});

test("Classifica livello: ordina i punteggi e restituisce la posizione del giocatore", async () => {
  const a = crea();
  const io = await a.giocatore("vega");
  const primo = await a.giocatore("altair");
  const terzo = await a.giocatore("sirio");
  for (const [giocatore, punti] of [[io, 1500], [primo, 1700], [terzo, 1300]]) {
    await a.U.ctx.storage.put("el:" + giocatore.id, punti);
  }

  const { status, j } = await a.chiama("/api/acc/classifica", {
    token: io.token, corpo: { tipo: "livello", lingua: "it" },
  });
  assert.equal(status, 200);
  assert.deepEqual(j.classifica.map(({ pos, valore, io }) => [pos, valore, io]), [
    [1, 1700, false], [2, 1500, true], [3, 1300, false],
  ]);
  assert.deepEqual(j.mia, { pos: 2, valore: 1500 });
  assert.equal(j.totale, 3);
});
