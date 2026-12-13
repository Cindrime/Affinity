import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Catena tra amici: la classifica cambia alla mezzanotte di Roma", async (t) => {
  const cambioGiorno = Date.parse("2026-12-13T23:00:00Z");
  t.mock.timers.enable({ apis: ["Date"], now: cambioGiorno - 1 });
  const { chiama, giocatore, U, orologio } = crea();
  orologio.ora = Date.now();
  const lettore = await giocatore("catenalettore");
  const alfa = await giocatore("catenaalfa");
  const beta = await giocatore("catenabeta");
  const gamma = await giocatore("catenagamma");
  const estraneo = await giocatore("catenaaltro");
  await U.ctx.storage.put("am:" + lettore.id, [beta.id, gamma.id, alfa.id]);

  async function salvaCatena(giocatore, giorno, punti) {
    const r = await chiama("/api/acc/salva", {
      token: giocatore.token,
      corpo: { dati: { nativa: { modi: { catena: { giorno, punti } } } } },
    });
    assert.deepEqual(r, { status: 200, j: { ok: true } });
  }
  function classifica(token, lingua) {
    return chiama("/api/acc/catena-amici", { token, intestazioni: { "accept-language": lingua } });
  }
  await salvaCatena(alfa, "2026-12-13", 45);
  await salvaCatena(beta, "2026-12-13", 20);
  await salvaCatena(estraneo, "2026-12-13", 90);
  assert.deepEqual(await classifica(lettore.token, "en"), {
    status: 200,
    j: { amici: [{ nick: alfa.nick, record: 45 }, { nick: beta.nick, record: 20 }] },
  });

  t.mock.timers.setTime(cambioGiorno);
  orologio.ora = Date.now();
  assert.deepEqual(await classifica(lettore.token, "pt-BR"), { status: 200, j: { amici: [] } });
  await salvaCatena(gamma, "2026-12-14", 12);
  await salvaCatena(estraneo, "2026-12-14", 99);
  const secondaSessione = await chiama("/api/acc/entra", {
    corpo: { chi: lettore.nick, password: "password-lunga" },
  });
  assert.equal(secondaSessione.status, 200);
  assert.ok(secondaSessione.j.token);
  assert.notEqual(secondaSessione.j.token, lettore.token);
  const attesa = { status: 200, j: { amici: [{ nick: gamma.nick, record: 12 }] } };
  assert.deepEqual(await classifica(lettore.token, "en"), attesa);
  assert.deepEqual(await classifica(secondaSessione.j.token, "pt-BR"), attesa);
});
