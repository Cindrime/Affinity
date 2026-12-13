import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("La classifica restituisce il piazzamento anche fuori dai primi cento", async () => {
  const app = crea();
  const io = await app.giocatore("orione");
  const storage = app.U.ctx.storage;
  const altri = Array.from({ length: 100 }, (_, i) => `giocatore${i + 1}`);
  for (const [i, nick] of altri.entries()) {
    await storage.put(`u:${nick}`, { nick });
    await storage.put(`el:${nick}`, 1200 - i);
  }
  await storage.put(`el:${io.id}`, 1000);
  await storage.put(`am:${io.id}`, [altri[0], altri[49]]);

  const classifica = async (ambito, tipo, lingua) => {
    const risposta = await app.chiama("/api/acc/classifica", {
      token: io.token,
      corpo: { ambito, tipo, lingua },
    });
    assert.equal(risposta.status, 200);
    return risposta.j;
  };

  const generale = await classifica("tutti", "livello", "en");
  assert.equal(generale.totale, 101);
  assert.deepEqual(generale.classifica.map(voce => voce.nick), altri);
  assert.ok(generale.classifica.every((voce, indice) => voce.pos === indice + 1 && !voce.io));
  assert.deepEqual(generale.mia, { pos: 101, valore: 1000 });

  const amici = await classifica("amici", "livello", "pt");
  assert.equal(amici.totale, 3);
  assert.deepEqual(amici.classifica.map(({ nick, pos, io }) => ({ nick, pos, io })), [
    { nick: altri[0], pos: 1, io: false },
    { nick: altri[49], pos: 2, io: false },
    { nick: io.nick, pos: 3, io: true },
  ]);
  assert.deepEqual(amici.mia, { pos: 3, valore: 1000 });

  assert.deepEqual(await classifica("tutti", "sconosciuta", "pt"), generale);
});
