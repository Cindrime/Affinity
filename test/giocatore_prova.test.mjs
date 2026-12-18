// «Giocatore di prova» (18/12/2026): tolto da classifica e statistiche, dati intatti.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("segnare un giocatore di prova lo toglie dalla classifica e dai conti, e si può annullare", async () => {
  const a = crea();
  const capo = await a.giocatore("capo", { admin: true });
  const luna = await a.giocatore("luna"), sole = await a.giocatore("sole");
  for (const g of [luna, sole]) await a.U.ctx.storage.put("el:" + g.id, g === luna ? 1100 : 1000);
  const nomi = async () => (await a.chiama("/api/acc/classifica", { token: sole.token, corpo: { tipo: "livello" } })).j.classifica.map((x) => x.nick);
  assert.ok((await nomi()).includes("luna"));
  // solo gli admin
  assert.equal((await a.chiama("/api/gestione/prova", { token: sole.token, corpo: { nick: "luna", prova: true } })).status, 403);
  const r = await a.chiama("/api/gestione/prova", { token: capo.token, corpo: { nick: "luna", prova: true } });
  assert.equal(r.status, 200);
  assert.equal(r.j.prova, true);
  assert.ok(!(await nomi()).includes("luna"));
  const elenco = await a.chiama("/api/gestione/elenco", { token: capo.token, corpo: {} });
  const x = (elenco.j.utenti || []).find((u) => u.nick === "luna");
  if (x) assert.equal(x.prova, true);
  // si annulla
  await a.chiama("/api/gestione/prova", { token: capo.token, corpo: { nick: "luna", prova: false } });
  assert.ok((await nomi()).includes("luna"));
});
