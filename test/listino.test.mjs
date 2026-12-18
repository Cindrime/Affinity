// Prezzi e premi in monete dal pannello (15/12/2026): eco/listino.js
import test from "node:test";
import assert from "node:assert/strict";
import { PREMI, PREZZI, pulisciListino, prezzoSpesa, regolaVoce } from "../eco/listino.js";
import * as C from "../eco/config.js";

test("listino: tiene solo voci note e numeri interi nei limiti", () => {
  assert.equal(PREZZI["aiuto-scudo"], 120);
  assert.equal(PREMI.costellazione, 50);
  assert.ok(!("video" in PREMI) && !("lampo" in PREMI));
  assert.deepEqual(pulisciListino({ prezzi: { "aiuto-scudo": 90, "aiuto-falso": 1, esploratore: 0 }, premi: { costellazione: 80, lampo: 5, missione: 2.5 } }),
    { prezzi: { "aiuto-scudo": 90 }, premi: { costellazione: 80 } });
  assert.equal(pulisciListino([1]), null);
});

test("listino: il server usa i valori dell'admin, se mancano quelli di base", () => {
  const l = { prezzi: { "aiuto-scudo": 90 }, premi: { costellazione: 80 } };
  assert.equal(prezzoSpesa(l, "aiuto-scudo"), 90);
  assert.equal(prezzoSpesa(l, "aiuto-gettoni3"), 75);
  assert.equal(prezzoSpesa(null, "aiuto-scudo"), 120);
  assert.equal(prezzoSpesa(l, "extra"), undefined);
  assert.equal(regolaVoce(l, "costellazione", C.VOCI.costellazione).monete, 80);
  assert.equal(regolaVoce(l, "missione", C.VOCI.missione).monete, 20);
  assert.equal(regolaVoce({ premi: { lampo: 999 } }, "lampo", C.VOCI.lampo).max, 60);
});

test("listino: i valori di base del pannello admin sono quelli del server", async () => {
  const { readFile } = await import("node:fs/promises");
  const dart = await readFile(new URL("../apps/gioco/lib/schermate/admin_contenuti.dart", import.meta.url), "utf8");
  const voci = [...dart.matchAll(/'([a-z0-9-]+)': \('[^']*', (\d+)\)/g)].map((m) => [m[1], +m[2]]);
  assert.ok(voci.length >= 15);
  for (const [k, n] of voci) assert.equal(n, k in PREZZI ? PREZZI[k] : PREMI[k], k);
  assert.deepEqual(voci.map(([k]) => k).sort(), [...Object.keys(PREZZI), ...Object.keys(PREMI)].sort());
});
