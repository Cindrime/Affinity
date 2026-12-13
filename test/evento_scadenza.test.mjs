import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("L’evento a tempo sparisce all’istante di scadenza", async (t) => {
  const scadenza = Date.parse("2026-12-12T20:30:00Z");
  t.mock.timers.enable({ apis: ["Date"], now: scadenza - 1 });
  const app = crea();
  const leggi = async (lingua) => {
    const risposta = await app.chiama("/api/evento", {
      intestazioni: { "accept-language": lingua },
    });
    assert.equal(risposta.status, 200);
    return risposta.j;
  };

  assert.deepEqual(await leggi("it"), { evento: null });
  const evento = {
    tipo: "punti",
    molt: 2,
    titolo: "Evento di prova",
    fino: new Date(scadenza).toISOString(),
  };
  await app.R.ctx.storage.put("evento", evento);

  assert.deepEqual(await leggi("en"), { evento });
  assert.deepEqual(await leggi("pt-BR"), { evento });

  t.mock.timers.setTime(scadenza);
  assert.deepEqual(await leggi("en"), { evento: null });
  t.mock.timers.setTime(scadenza + 1);
  assert.deepEqual(await leggi("pt-BR"), { evento: null });

  await app.R.ctx.storage.put("evento", { ...evento, fino: "" });
  assert.deepEqual(await leggi("it"), { evento: null });
});
