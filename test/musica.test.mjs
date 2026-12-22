// Musica di sottofondo dal server (eco/musica.js): elenco per periodo, file presenti, manifesto.
import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync, statSync } from "node:fs";
import { BRANI, musicaPubblica } from "../eco/musica.js";
import { attive } from "../eco/aspetto.js";
import { perId } from "../eco/interruttori.js";

const ids = (ora) => musicaPubblica(Date.parse(ora)).brani.map((b) => b.id);
const natalizi = BRANI.filter((b) => b.festa === "natale").map((b) => b.id);
const sempre = BRANI.filter((b) => !b.festa).map((b) => b.id);

test("i brani di Natale ci sono solo nel tema di Natale (fino al 6/1 compreso, ora di Roma)", () => {
  assert.deepEqual(ids("2026-12-13T19:00:00Z"), [...natalizi, ...sempre]);
  assert.deepEqual(ids("2027-01-06T22:30:00Z"), [...natalizi, ...sempre], "6/1 alle 23:30 di Roma");
  assert.deepEqual(ids("2027-01-06T23:30:00Z"), sempre, "7/1 dopo mezzanotte di Roma");
  assert.deepEqual(ids("2027-06-01T10:00:00Z"), sempre);
  assert.deepEqual(ids("2027-12-04T10:00:00Z"), sempre);
  assert.deepEqual(ids("2027-12-05T10:00:00Z"), [...natalizi, ...sempre], "tornano 3 giorni prima del Natale dopo");
  const b = musicaPubblica(Date.parse("2026-12-13T19:00:00Z")).brani.find((x) => x.festa === "natale");
  assert.equal(b.al, "2027-01-06T23:00:00.000Z");
});

test("ogni brano ha il suo file, leggero, e un indirizzo con la versione", () => {
  for (const b of BRANI) {
    const f = new URL(".." + b.file, import.meta.url);
    assert.ok(existsSync(f), b.file);
    assert.ok(statSync(f).size < 3_000_000, b.file + " sotto 3 MB");
    assert.match(b.id, /^[a-z0-9_]{1,60}$/);
  }
  for (const b of musicaPubblica().brani) assert.match(b.url, /^\/musica\/[a-z0-9_]+\.m4a\?v=\d+$/);
});

test("le scene del server sono quelle usate dalle schermate, e ognuna ha il suo brano", () => {
  const nomi = new Set(BRANI.flatMap((b) => b.scene || []));
  const attese = ["casa", "solo", "duello", "battaglia", "party", "telepatia", "impostore", "finale", "premiazione", "detective", "avventura"];
  assert.deepEqual([...nomi].sort(), [...attese].sort());
  assert.deepEqual(musicaPubblica().brani.find((b) => b.id === "gravita").scene, ["duello"]);
});

test("il manifesto di /api/aspetto porta la musica e l'interruttore admin esiste acceso", () => {
  const m = attive({ versione: 1 }, Date.parse("2026-12-20T12:00:00Z"));
  assert.equal(m.musica.brani.length, BRANI.length);
  const v = perId.get("funzioni.musica_server");
  assert.equal(v.dove, "aspetto");
  assert.equal(v.predefinito, true);
});
