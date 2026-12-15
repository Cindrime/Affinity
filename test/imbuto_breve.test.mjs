// Riquadro «Nuovi giocatori» della home admin (15/12/2026): riassunto dell'imbuto in /api/gestione/numerini.
import test from "node:test";
import assert from "node:assert/strict";
import { imbutoBreve } from "../worker.js";

test("imbuto breve: ultimi 7 giorni, oggi e giorno dopo solo dei giorni finiti", () => {
  const righe = [
    { giorno: "2026-12-15", inst: 9, gioc: 7, trov: 5, g2: 0, g2Pronto: false },
    { giorno: "2026-12-14", inst: 10, gioc: 8, trov: 6, g2: 0, g2Pronto: false },
    { giorno: "2026-12-12", inst: 20, gioc: 15, trov: 10, g2: 6, g2Pronto: true },
    { giorno: "2026-12-01", inst: 100, gioc: 90, trov: 80, g2: 40, g2Pronto: true },
  ];
  const r = imbutoBreve({ oggi: "2026-12-15", righe });
  assert.deepEqual(r, { giorni: 7, inst: 39, gioc: 30, trov: 21, g2: 6, g2Su: 20, oggi: { inst: 9, gioc: 7, trov: 5 } });
  assert.equal(imbutoBreve(null).inst, 0);
});
