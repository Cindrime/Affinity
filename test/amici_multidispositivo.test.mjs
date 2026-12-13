import test from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Aggiunta e rimozione di un amico sono ripetibili da due sessioni", async () => {
  const a = crea();
  const primo = await a.giocatore("faroprova");
  const secondo = await a.giocatore("rivaprova");
  const accesso = await a.chiama("/api/acc/entra", {
    corpo: { chi: primo.nick, password: "password-lunga" },
  });
  assert.equal(accesso.status, 200);
  assert.equal(accesso.j.profilo.id, primo.id);
  assert.notEqual(accesso.j.token, primo.token);

  const chiama = (token, azione, corpo, lingua = "en") => a.chiama("/api/acc/" + azione, {
    token,
    corpo,
    intestazioni: { "accept-language": lingua },
  });
  const amici = async (token) => {
    const r = await chiama(token, "amici");
    assert.equal(r.status, 200);
    return r.j;
  };
  const nick = (lista) => lista.map(amico => amico.nick);
  const rubrica = await amici(secondo.token);
  assert.ok(rubrica.codice);
  assert.deepEqual(rubrica.amici, []);

  const aggiunta = await chiama(primo.token, "amico-aggiungi", { codice: ` ${rubrica.codice.toLowerCase()} ` });
  assert.equal(aggiunta.status, 200);
  assert.equal(aggiunta.j.ok, true);
  assert.deepEqual(nick(aggiunta.j.amici), [secondo.nick]);
  assert.deepEqual(await chiama(accesso.j.token, "amico-aggiungi", { codice: ` @${secondo.nick.toUpperCase()} ` }, "pt-BR"), aggiunta);
  assert.deepEqual(nick((await amici(secondo.token)).amici), [primo.nick]);

  const rimuovi = { nick: secondo.nick.toUpperCase() };
  const rimossa = { status: 200, j: { ok: true, amici: [] } };
  assert.deepEqual(await chiama(accesso.j.token, "amico-togli", rimuovi, "pt-BR"), rimossa);
  assert.deepEqual(await chiama(primo.token, "amico-togli", rimuovi), rimossa);
  assert.deepEqual((await amici(secondo.token)).amici, []);
});
