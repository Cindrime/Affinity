// Catalogo dei 15.000 concetti (25/12/2026): il server ricorda quali Mira ha già provato e dà al pod tutta la coda.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { INTERRUTTORI } from "../eco/interruttori.js";

const K = "k=segreto-di-prova";

test("concetti provati: solo col token, uno per id, id controllato", async () => {
  const a = crea();
  assert.equal((await a.chiama("/api/enigmi-concetti")).status, 403);
  assert.equal((await a.chiama("/api/enigmi-concetti", { corpo: { id: "CA066" } })).status, 403);
  assert.deepEqual((await a.chiama("/api/enigmi-concetti?" + K)).j.provati, {});
  assert.equal((await a.chiama("/api/enigmi-concetti?" + K, { corpo: { id: "../q:1" } })).status, 400);
  await a.chiama("/api/enigmi-concetti?" + K, { corpo: { id: "CA066", parola: "ago", creato: false, esito: "scartata" } });
  await a.chiama("/api/enigmi-concetti?" + K, { corpo: { id: "CA066", parola: "ago", creato: true, esito: "salvato" } });
  await a.chiama("/api/enigmi-concetti?" + K, { corpo: { id: "Q3863", parola: "asteroide", creato: true } });
  const p = (await a.chiama("/api/enigmi-concetti?" + K)).j.provati;
  assert.deepEqual(Object.keys(p).sort(), ["CA066", "Q3863"]);
  assert.equal(p.CA066.creato, true); assert.equal(p.CA066.parola, "ago");
});

test("col token il pod vede anche gli enigmi in «Da approvare», a pagine", async () => {
  const a = crea();
  const indizi = ["uno", "due", "tre", "quattro", "cinque"];
  await a.chiama("/api/enigmi?" + K, { corpo: [{ parola: "ago", origine: "mira-v2", indizi }, { parola: "gabbiano", origine: "mira-v2", indizi }] });
  const r = (await a.chiama("/api/enigmi?tutti=1&da=0&" + K)).j;
  assert.deepEqual(r.enigmi.map((e) => e.parola), ["ago", "gabbiano"]);
  assert.equal((await a.chiama(`/api/enigmi?tutti=1&da=${r.n}&${K}`)).j.enigmi.length, 0);
  assert.equal((await a.chiama("/api/enigmi")).j.enigmi.length, 0, "senza tutti=1 la coda non si vede");
});

test("interruttore «Concetti pronti per Mira» acceso di base", () => {
  const v = INTERRUTTORI.find((x) => x.id === "funzioni.concetti_mira");
  assert.equal(v.predefinito, true); assert.equal(v.dove, "aspetto");
});
