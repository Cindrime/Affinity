import assert from "node:assert/strict";
import { test } from "node:test";
import { Aspetto } from "../eco/aspetto.js";
import { crea, storage } from "./ambiente.mjs";

test("un nuovo badge manuale usa il catalogo e la Posta delle app attuali", async () => {
  const aspetto = new Aspetto({ storage: storage() }, {});
  const a = crea({
    ASPETTO: { idFromName: () => 1, get: () => ({ fetch: (r) => aspetto.fetch(r) }) },
  });
  const badge = "x_emblema_di_prova";
  const nome = {
    it: "Stella di prova",
    en: "Test star",
    es: "Estrella de prueba",
    fr: "Étoile de test",
    de: "Teststern",
    pt: "Estrela de teste",
  };
  await aspetto.ctx.storage.put("manifesto", {
    versione: 1,
    premi: {
      [badge]: {
        tipo: "emblema",
        stato: "pubblicato",
        nome,
        regola: { misura: "manuale", soglia: 1 },
      },
    },
  });

  const catalogo = await a.chiama("/api/aspetto");
  assert.equal(catalogo.status, 200);
  assert.deepEqual(catalogo.j.premi[badge].nome, nome);
  assert.equal(catalogo.j.premi[badge].tipo, "emblema");
  assert.equal(catalogo.j.premi[badge].regola.misura, "manuale");

  const g = await a.giocatore("stellaprova", { monete: 12, saldoServer: true });
  const prima = await a.U.ctx.storage.get("eco:" + g.id);
  assert.equal(prima.monete, 12);
  await a.U.regalo(g.id, { oggetto: badge, messaggio: nome.it });

  const posta = await a.chiama("/api/acc/regali", { token: g.token });
  assert.equal(posta.status, 200);
  assert.equal(posta.j.regali.length, 1);
  const [regalo] = posta.j.regali;
  assert.equal(typeof regalo.id, "string");
  assert.equal(regalo.oggetto, badge);
  assert.equal(regalo.messaggio, nome.it);
  for (const campo of ["monete", "punti", "gettoni", "scudi"]) {
    assert.equal(regalo[campo] ?? 0, 0);
  }
  const conferma = await a.chiama("/api/acc/regali-ok", { token: g.token, corpo: { ids: [regalo.id] } });
  assert.deepEqual(conferma, { status: 200, j: { ok: true } });
  assert.deepEqual(await a.chiama("/api/acc/regali", { token: g.token }), { status: 200, j: { regali: [], cancellate: [] } });
  assert.deepEqual(await a.U.ctx.storage.get("eco:" + g.id), prima);
});
