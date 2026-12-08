// App Store 1.2: segnalare e bloccare un giocatore.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("segnala e blocca: niente più amicizia, inviti o nuove richieste", async () => {
  const a = crea();
  const io = await a.giocatore("mario"), lui = await a.giocatore("disturbo");
  assert.equal((await a.chiama("/api/acc/amico-aggiungi", { token: lui.token, corpo: { codice: "mario" } })).status, 200);
  const seg = await a.chiama("/api/acc/giocatore-segnala", { token: io.token, corpo: { nick: "@disturbo", motivo: "nickname offensivo" } });
  assert.equal(seg.status, 200);
  const bug = [...(await a.U.ctx.storage.list({ prefix: "bug:" })).values()].find((x) => x.segnalato === "disturbo");
  assert.ok(bug && bug.testo.includes("nickname offensivo"));
  const bl = await a.chiama("/api/acc/giocatore-blocca", { token: io.token, corpo: { nick: "disturbo" } });
  assert.equal(bl.status, 200);
  assert.equal(bl.j.amici.length, 0);
  assert.equal((await a.chiama("/api/acc/amico-aggiungi", { token: lui.token, corpo: { codice: "mario" } })).status, 403);
  assert.equal((await a.chiama("/api/acc/duello-invita", { token: lui.token, corpo: { nick: "mario" } })).status, 400);
  assert.equal((await a.chiama("/api/acc/sfida-crea", { token: lui.token, corpo: { nick: "mario", enigma: "x" } })).status, 400);
  assert.equal((await a.chiama("/api/acc/giocatore-blocca", { token: io.token, corpo: { nick: "mario" } })).status, 404);
});
