import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("Profilo pubblico: espone solo i campi pubblici e distingue le risposte di errore", async () => {
  const app = crea();
  const visitatore = await app.giocatore("visitatore");
  const titolare = await app.giocatore("orione", { monete: 125, punti: 800 });
  const rotta = "/api/acc/profilo-pubblico";
  const campiPubblici = [
    "amico", "club", "cornice", "da", "duello", "elo", "gradoIndice", "io",
    "livello", "mese", "nick", "partite", "ritratto", "serie", "settimana",
    "titolo", "ultimo", "vittorie",
  ];

  const profili = [];
  for (const lingua of ["en", "pt"]) {
    const risposta = await app.chiama(rotta, {
      token: visitatore.token,
      corpo: { nick: "@Orione", lingua },
    });
    assert.equal(risposta.status, 200);
    assert.deepEqual(Object.keys(risposta.j).sort(), campiPubblici);
    assert.equal(risposta.j.nick, titolare.nick);
    assert.equal(risposta.j.livello, 3);
    assert.equal(risposta.j.io, false);
    profili.push(risposta.j);
  }
  assert.deepEqual(profili[0], profili[1]);

  const proprio = await app.chiama(rotta, {
    token: titolare.token,
    corpo: { nick: titolare.nick, lingua: "pt" },
  });
  assert.equal(proprio.status, 200);
  assert.deepEqual(proprio.j, { ...profili[0], io: true });

  for (const nick of ["", "giocatore-assente"]) {
    const assente = await app.chiama(rotta, {
      token: visitatore.token,
      corpo: { nick, lingua: "en" },
    });
    assert.equal(assente.status, 404);
    assert.deepEqual(Object.keys(assente.j), ["errore"]);
    assert.ok(assente.j.errore);
  }

  const ospite = await app.chiama(rotta, { corpo: { nick: titolare.nick, lingua: "pt" } });
  assert.equal(ospite.status, 401);
  assert.deepEqual(Object.keys(ospite.j), ["errore"]);
  assert.ok(ospite.j.errore);
});
