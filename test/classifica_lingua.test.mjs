// Classifica mondiale: ogni giocatore porta la sua lingua (bandierina nell'app).
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("classifica: la lingua del giocatore arriva nella riga", async () => {
  const a = crea();
  const io = await a.giocatore("marie");
  await a.U.ctx.storage.put("el:" + io.id, 1500);
  const r = await a.chiama("/api/acc/classifica", { token: io.token, corpo: { tipo: "livello", lingua: "fr" } });
  assert.equal(r.status, 200);
  assert.equal(r.j.classifica[0].lingua, "fr");
  const r2 = await a.chiama("/api/acc/classifica", { token: io.token, corpo: { tipo: "livello", lingua: "zz" } });
  assert.equal(r2.j.classifica[0].lingua, "fr");
});
