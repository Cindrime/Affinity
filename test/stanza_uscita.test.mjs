import test from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Uscire dalla sala d'attesa trasferisce la guida e chiude la stanza quando resta vuota", async (t) => {
  t.mock.method(Date, "now", () => Date.parse("2026-12-05T10:00:00Z"));
  const a = crea();
  const fondatore = await a.giocatore("ospitestanza");
  const invitato = await a.giocatore("invitostanza");
  const secondaSessione = await a.chiama("/api/acc/entra", {
    corpo: { chi: fondatore.nick, password: "password-lunga" },
  });
  assert.equal(secondaSessione.status, 200);
  assert.equal(secondaSessione.j.profilo.id, fondatore.id);
  assert.notEqual(secondaSessione.j.token, fondatore.token);

  const stanza = await a.chiama("/api/acc/stanza-crea", {
    token: fondatore.token,
    corpo: { modo: "2v2", enigmi: ["prova-1", "prova-2", "prova-3"] },
  });
  assert.equal(stanza.status, 200);
  assert.equal(stanza.j.stanza.ioHost, true);
  const corpo = { codice: stanza.j.stanza.codice };
  const chiama = (token, azione, lingua = "en") => a.chiama("/api/acc/stanza-" + azione, {
    token,
    corpo,
    intestazioni: { "accept-language": lingua },
  });
  const entra = await chiama(invitato.token, "entra");
  assert.equal(entra.status, 200);
  assert.equal(entra.j.stanza.ioHost, false);
  assert.equal(entra.j.stanza.giocatori.length, 2);

  const esce = await chiama(fondatore.token, "esci");
  assert.equal(esce.status, 200);
  assert.equal(esce.j.stanza.host, invitato.nick);
  assert.deepEqual(await chiama(secondaSessione.j.token, "esci", "pt-BR"), {
    status: 403,
    j: { errore: "Non sei in questa stanza." },
  });
  const rimasto = await chiama(invitato.token, "stato", "pt-BR");
  assert.equal(rimasto.status, 200);
  assert.equal(rimasto.j.stanza.ioHost, true);
  assert.equal(rimasto.j.stanza.round, -1);
  assert.deepEqual(rimasto.j.stanza.giocatori.map(g => g.nick), [invitato.nick]);

  assert.deepEqual(await chiama(invitato.token, "esci"), { status: 200, j: { ok: true } });
  assert.deepEqual(await chiama(invitato.token, "stato"), {
    status: 404,
    j: { errore: "Stanza non trovata o scaduta." },
  });
});
