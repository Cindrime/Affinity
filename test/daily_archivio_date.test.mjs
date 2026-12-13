import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("L’Archivio Daily fa scorrere la finestra di 30 giorni alla mezzanotte di Roma", async (t) => {
  const mezzanotte = Date.parse("2026-12-12T23:00:00Z");
  t.mock.timers.enable({ apis: ["Date"], now: mezzanotte - 1 });
  const app = crea();
  const date = ["2026-11-12", "2026-11-13", "2026-12-11", "2026-12-12", "2026-12-13"];
  const lingue = Object.fromEntries(["it", "en", "es", "pt", "fr", "de"].map(lingua => [
    lingua,
    { accettate: [`parola-${lingua}`], indizi: ["uno", "due", "tre", "quattro", "cinque"] },
  ]));
  const leggi = async (lingua) => {
    const risposta = await app.chiama("/api/daily/archivio", {
      intestazioni: { "accept-language": lingua },
    });
    assert.equal(risposta.status, 200);
    return risposta.j;
  };
  assert.deepEqual(await leggi("it"), { oggi: "2026-12-12", giorni: [] });

  for (const [indice, giorno] of date.entries()) {
    const numero = indice + 1;
    const id = `aehtra-${numero}`;
    await app.R.ctx.storage.put(`dy:${giorno}`, id);
    await app.R.ctx.storage.put(`q:${String(numero).padStart(9, "0")}`, { id, lingue });
  }

  const verifica = (archivio, oggi, giorni) => {
    assert.equal(archivio.oggi, oggi);
    assert.deepEqual(archivio.giorni.map(voce => voce.giorno), giorni);
    for (const voce of archivio.giorni) {
      assert.equal(voce.enigma.id, `aehtra-${date.indexOf(voce.giorno) + 1}`);
      assert.equal(voce.enigma.daily, true);
      assert.deepEqual(voce.enigma.lingue, lingue);
    }
  };

  verifica(await leggi("en"), "2026-12-12", ["2026-12-11", "2026-11-13", "2026-11-12"]);
  t.mock.timers.setTime(mezzanotte);
  const dopo = await leggi("pt-BR");
  verifica(dopo, "2026-12-13", ["2026-12-12", "2026-12-11", "2026-11-13"]);
  assert.deepEqual(await leggi("en"), dopo);
});
