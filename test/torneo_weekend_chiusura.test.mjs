import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("Il Torneo del weekend conserva il risultato alla mezzanotte di Roma", async (t) => {
  const domenica = Date.parse("2026-12-13T22:59:59Z");
  t.mock.timers.enable({ apis: ["Date"], now: domenica });
  const a = crea();
  const { token } = await a.giocatore("FinalistaWeekend");
  const enigmi = await a.enigmi(5);
  const primo = await a.R.ctx.storage.get("q:000000001");
  const secondo = await a.R.ctx.storage.get("q:000000002");
  const weekend = "2026-12-12";
  await a.U.ctx.storage.put(`tn:${weekend}`, { membri: {}, enigmi, weekendRivali: {} });

  const aperto = await a.chiama("/api/acc/torneo", { token });
  assert.equal(aperto.status, 200);
  assert.equal(aperto.j.weekend, weekend);
  assert.equal(aperto.j.attivo, true);
  assert.deepEqual(aperto.j.enigmi, enigmi);

  const esito = { weekend, risolta: true, indizi: 2, secondi: 60, lingua: "it" };
  const domenicale = await a.chiama("/api/acc/torneo-esito", {
    token,
    corpo: { ...esito, indice: 0, enigma: primo.id, parola: primo.parola },
  });
  assert.equal(domenicale.status, 200);
  assert.deepEqual(domenicale.j.mio, { punti: 85, fatti: [0] });

  t.mock.timers.setTime(domenica + 1000);
  const tardivo = await a.chiama("/api/acc/torneo-esito", {
    token,
    corpo: { ...esito, indice: 1, enigma: secondo.id, parola: secondo.parola },
  });
  assert.equal(tardivo.status, 400);

  const chiuso = await a.chiama("/api/acc/torneo", { token });
  assert.equal(chiuso.status, 200);
  assert.equal(chiuso.j.weekend, weekend);
  assert.equal(chiuso.j.attivo, false);
  assert.deepEqual(chiuso.j.mio, domenicale.j.mio);
});
