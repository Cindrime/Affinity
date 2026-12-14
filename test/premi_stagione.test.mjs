import test from "node:test";
import assert from "node:assert/strict";
import { configStagione, premioStagione } from "../eco/premi_stagione.js";
import { INTERRUTTORI } from "../eco/interruttori.js";
import { storage } from "./ambiente.mjs";

test("Premi stagione: i numeri predefiniti sono quelli di sempre", async () => {
  const cfg = await configStagione(storage());
  assert.equal(cfg.attivo, true);
  const m = i => premioStagione(cfg, i)?.monete;
  assert.deepEqual([m(0), m(1), m(8), m(9), m(10), m(99), m(100)], [1000, 400, 400, 400, 100, 100, undefined]);
  assert.equal(premioStagione(cfg, 0).oggetto, "stagione_campione");
  assert.equal(premioStagione(cfg, 1).oggetto, "stagione_elite");
  assert.equal(premioStagione(cfg, 10).oggetto, "stagione_stella");
});

test("Premi stagione: valori regolabili, valori sbagliati tornano ai predefiniti", async () => {
  const st = storage();
  await st.put("cfg:stagione-premi:v1", { version: 1, campione: 500, elite: -3, stella: "x", finoA: 5, finoAElite: 20 });
  const cfg = await configStagione(st);
  assert.deepEqual([cfg.campione, cfg.elite, cfg.stella, cfg.finoA, cfg.finoAElite], [500, 400, 100, 5, 5]);
  assert.equal(premioStagione(cfg, 5), null);
  await st.put("cfg:stagione-premi:v1", { version: 1, attivo: false });
  assert.equal((await configStagione(st)).attivo, false);
});

test("Premi stagione: voce nel pannello accesa e delicata", () => {
  const v = INTERRUTTORI.find(i => i.id === "premi-stagione");
  assert.ok(v && v.predefinito === true && v.delicato === true && v.chiave === "cfg:stagione-premi:v1");
});
