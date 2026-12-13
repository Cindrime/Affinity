import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("difficoltà pubblica: stima, livello provvisorio e livello confermato", async () => {
  const a = crea();
  await a.R.ctx.storage.put({
    "pd:paroladue": { g: 2, v: 2, i: 2, t: 2, n2: 2, p1: 2 },
    "pd:parolatre": { g: 3, v: 3, i: 3, t: 3, n2: 3, p1: 3 },
    "pd:parolanove": { g: 9, v: 9, i: 9, t: 9, n2: 9, p1: 9 },
    "pd:paroladieci": { g: 10, v: 10, i: 10, t: 10, n2: 10, p1: 10 },
  });

  const chiama = (lingua, opzioni = "") =>
    a.chiama("/api/difficolta?lingua=" + lingua + opzioni, {
      intestazioni: { "accept-language": lingua },
    });
  const prima = await chiama("en");
  assert.equal(prima.status, 200);
  assert.ok(Number.isFinite(Date.parse(prima.j.quando)));
  assert.deepEqual(prima.j, {
    quando: prima.j.quando,
    partenza: { paroladue: "normal" },
    parole: {
      parolatre: { g: 3, v: 3, i: 1, livello: "normal", provvisorio: true },
      parolanove: { g: 9, v: 9, i: 1, livello: "normal", provvisorio: true },
      paroladieci: { g: 10, v: 10, i: 1, livello: "easy" },
    },
  });

  assert.deepEqual(await chiama("pt-BR"), prima);
  assert.deepEqual(await chiama("zz", "&dettagli="), prima);
  const dettagli = await chiama("fr", "&dettagli=1");
  assert.equal(dettagli.status, 200);
  assert.equal(dettagli.j.quando, prima.j.quando);
  assert.equal(dettagli.j.regole.minimo, 10);
  assert.equal(dettagli.j.parole.paroladue.provvisorio, true);
  assert.equal(dettagli.j.parole.paroladieci.primo, 100);
});
