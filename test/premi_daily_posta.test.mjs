import test from "node:test";
import assert from "node:assert/strict";
import { confermaRegaliDaily, regaliDailyInAttesa } from "../eco/premi_daily_posta.js";
import { crea, storage } from "./ambiente.mjs";

async function registra(st, account, oggetto, extra = {}) {
  const id = `premi-daily:${account}:${oggetto}`;
  const sblocco = { giorno: "2026-12-24", versione: 1, regalo: { id, oggetto, monete: 0 }, ...extra };
  await st.put(id, sblocco);
  return sblocco;
}

test("I badge Daily in attesa restano leggibili anche con la Posta piena", async () => {
  const a = crea();
  const g = await a.giocatore("postapremi", { monete: 12, saldoServer: true });
  const st = a.U.ctx.storage;
  const account = { attivo: true, account: g.id };
  const saldo = await st.get("eco:" + g.id);
  const primo = await registra(st, g.id, "prova-daily-04");
  const secondo = await registra(st, g.id, "prova-daily-12");
  const terzo = await registra(st, g.id, "prova-daily-24");
  const attesi = [primo.regalo, secondo.regalo, terzo.regalo];

  assert.deepEqual(await regaliDailyInAttesa(st, account), attesi);
  for (let i = 1; i <= 51; i++) {
    await a.U.regalo(g.id, { id: "messaggio-" + i, messaggio: "Messaggio di prova" });
  }
  const posta = await a.chiama("/api/acc/regali", { token: g.token });
  assert.equal(posta.status, 200);
  assert.equal(posta.j.regali.length, 50);
  assert.equal(posta.j.regali[0].id, "messaggio-2");
  assert.deepEqual(await regaliDailyInAttesa(st, account), attesi);

  await Promise.all([
    confermaRegaliDaily(st, { ...account, ids: [primo.regalo.id, primo.regalo.id] }),
    confermaRegaliDaily(st, { ...account, ids: [primo.regalo.id, secondo.regalo.id, "messaggio-2"] }),
  ]);
  assert.deepEqual(await regaliDailyInAttesa(st, account), [terzo.regalo]);
  assert.deepEqual(await st.get(primo.regalo.id), { ...primo, ritirato: true });
  assert.deepEqual(await st.get(secondo.regalo.id), { ...secondo, ritirato: true });
  assert.deepEqual(await a.chiama("/api/acc/regali", { token: g.token }), posta);
  assert.deepEqual(await st.get("eco:" + g.id), saldo);
});

test("La consegna è spenta per impostazione predefinita e usa solo badge cosmetici dell'account", async () => {
  const st = storage();
  const vicino = await registra(st, "prova-2", "prova-daily-04");
  const proprio = await registra(st, "prova", "prova-daily-04");
  await registra(st, "prova", "prova-daily-12", { versione: 2 });
  const id = "premi-daily:prova:prova-daily-24";
  await registra(st, "prova", "prova-daily-24", { regalo: { id, oggetto: "prova-daily-24", monete: 10 } });

  assert.deepEqual(await regaliDailyInAttesa(st, { account: "prova" }), []);
  await confermaRegaliDaily(st, { account: "prova", ids: [proprio.regalo.id] });
  const account = { attivo: true, account: "prova" };
  assert.deepEqual(await regaliDailyInAttesa(st, account), [proprio.regalo]);
  await confermaRegaliDaily(st, { ...account, ids: [vicino.regalo.id, id, "premi-daily:prova:inesistente"] });
  assert.deepEqual(await regaliDailyInAttesa(st, account), [proprio.regalo]);
  assert.deepEqual(await st.get(vicino.regalo.id), vicino);
  assert.equal((await st.get(id)).ritirato, undefined);
});
