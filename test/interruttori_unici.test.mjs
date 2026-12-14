import test from "node:test";
import assert from "node:assert/strict";
import { INTERRUTTORI } from "../eco/interruttori.js";

test("Interruttori: ogni voce compare una sola volta nel pannello", () => {
  const visti = new Map();
  for (const v of INTERRUTTORI) visti.set(v.id, (visti.get(v.id) || 0) + 1);
  assert.deepEqual([...visti].filter(([, n]) => n > 1).map(([id]) => id), []);
});

test("Interruttori: due voci non scrivono nella stessa chiave e campo", () => {
  const chiavi = new Map();
  for (const v of INTERRUTTORI) {
    if (!v.chiave) continue;
    const k = v.dove + "|" + v.chiave + "|" + (v.campo || "");
    chiavi.set(k, (chiavi.get(k) || []).concat(v.id));
  }
  assert.deepEqual([...chiavi].filter(([, ids]) => ids.length > 1), []);
});
