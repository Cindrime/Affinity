import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("versione pubblica: senza avviso il client riceve versione nulla", async () => {
  const a = crea();
  const risposta = await a.chiama("/api/versione");
  assert.equal(risposta.status, 200);
  assert.deepEqual(risposta.j, { versione: null });
  assert.equal(await a.R.ctx.storage.get("versione"), undefined);
});

test("versione pubblica: riletture anonime mostrano lo stesso avviso nelle sei lingue", async () => {
  const a = crea();
  const avviso = { nome: "9.0.0", build: 900, note: "Avviso fittizio", quando: "2026-12-01T08:00:00.000Z" };
  await a.R.ctx.storage.put("versione", avviso);
  const lingue = ["it", "en", "es", "fr", "de", "pt-BR", "zz"];

  for (const lingua of lingue) {
    const risposta = await a.chiama("/api/versione", { intestazioni: { "Accept-Language": lingua } });
    assert.equal(risposta.status, 200, lingua);
    assert.deepEqual(risposta.j, { versione: avviso }, lingua);
  }

  const ripetuta = await a.chiama("/api/versione", { intestazioni: { "Accept-Language": "pt-BR" } });
  assert.equal(ripetuta.status, 200);
  assert.deepEqual(ripetuta.j, { versione: avviso });
  assert.deepEqual(await a.R.ctx.storage.get("versione"), avviso);
});
