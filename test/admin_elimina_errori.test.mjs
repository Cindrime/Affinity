// Admin › Diagnostica: si possono eliminare gli errori dell'app (uno o tutti).
import { test } from "node:test";
import assert from "node:assert/strict";
import { storage } from "./ambiente.mjs";
import { Raccolta } from "../worker.js";

const chiama = (r, metodo, corpo) => r.fetch(new Request("https://x/api/errori", corpo ? { method: metodo, body: JSON.stringify(corpo) } : undefined)).then((x) => x.json());

test("errori: elimina uno, poi svuota tutti", async () => {
  const st = storage();
  await st.put("err:aaaa", { h: "aaaa", messaggio: "uno", ultimo: "2026-01-01" });
  await st.put("err:bbbb", { h: "bbbb", messaggio: "due", ultimo: "2026-01-02" });
  const r = new Raccolta({ storage: st }, {});
  assert.equal((await chiama(r, "GET")).errori.length, 2);
  assert.deepEqual((await chiama(r, "POST", { h: "aaaa" })).errori.map((x) => x.h), ["bbbb"]);
  assert.equal((await chiama(r, "POST", { tutti: true })).errori.length, 0);
});
