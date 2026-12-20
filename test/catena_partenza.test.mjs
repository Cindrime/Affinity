import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("Catena • classifica privata per giorno di Roma e partenza, comprese le versioni precedenti", async t => {
  // Mezzanotte di Roma in ora legale, un'ora diversa dal caso invernale.
  const mezzanotte = Date.parse("2026-07-14T22:00:00Z");
  t.mock.timers.enable({ apis: ["Date"], now: mezzanotte - 1 });
  const a = crea();
  a.orologio.ora = Date.now();
  const io = await a.giocatore("capocatena");
  const anna = await a.giocatore("annacatena");
  const eva = await a.giocatore("evacatena");
  const leo = await a.giocatore("leocatena");
  const tom = await a.giocatore("tomcatena");
  await a.U.ctx.storage.put("am:" + io.id, [anna.id, eva.id, leo.id]);
  const oggi = { giorno: "2026-07-14", partenza: "gen-0081176623181d6a7881" };
  const domani = { giorno: "2026-07-15", partenza: "gen-0167fa89102534468ef0" };
  const salva = async (g, modi) => {
    const r = await a.chiama("/api/acc/salva", {
      token: g.token, corpo: { dati: { nativa: { modi } } },
    });
    assert.equal(r.status, 200);
  };
  const classifica = corpo => a.chiama("/api/acc/catena-amici", { token: io.token, corpo });
  await salva(anna, { catenaSfida: { ...oggi, punti: 63 } });
  await salva(eva, { catenaSfida: { ...oggi, partenza: domani.partenza, punti: 80 } });
  await salva(leo, { catena: { giorno: oggi.giorno, punti: 41 } });
  await salva(tom, { catenaSfida: { ...oggi, punti: 99 } });
  for (const lingua of ["de", "it", "fr", "es", "en", "pt"]) {
    assert.deepEqual(await classifica({ ...oggi, lingua }), {
      status: 200, j: { ...oggi, amici: [{ nick: anna.nick, record: 63 }] },
    });
  }
  assert.deepEqual((await classifica({})).j, { amici: [{ nick: leo.nick, record: 41 }] });
  assert.equal((await classifica({ giorno: oggi.giorno })).status, 400);
  t.mock.timers.setTime(mezzanotte);
  a.orologio.ora = Date.now();
  await salva(eva, { catenaSfida: { ...domani, punti: 45 } });
  assert.deepEqual((await classifica(oggi)).j, { giorno: domani.giorno, amici: [] });
  assert.deepEqual((await classifica(domani)).j, { ...domani, amici: [{ nick: eva.nick, record: 45 }] });
});
