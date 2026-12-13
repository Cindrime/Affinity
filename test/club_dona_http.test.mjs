import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("Donazioni del Club via HTTP: tre gettoni in Posta e rifiuto oltre il limite", async (t) => {
  const { chiama, giocatore } = crea();
  const destinatario = await giocatore("chiedegettoni");
  const donatori = [];
  for (const nick of ["donatoreuno", "donatoredue", "donatoretre"]) {
    donatori.push(await giocatore(nick));
  }
  const esterno = await giocatore("donazesterno");
  const nome = "Club prova donazioni";
  const api = (rotta, token, corpo, lingua = "en") => chiama("/api/acc/" + rotta, {
    token, corpo, intestazioni: { "accept-language": lingua },
  });
  const creazione = await api("club-crea", destinatario.token, { nome });
  assert.equal(creazione.status, 200);
  for (const { token } of donatori) {
    const ingresso = await api("club-entra", token, { nome });
    assert.equal(ingresso.status, 200);
    assert.equal(ingresso.j.club.nome, nome);
  }

  const richiesta = await api("club-chiedi", destinatario.token, {});
  assert.equal(richiesta.status, 200);
  const stato = (io, ricevuti) => [{ nick: destinatario.nick, ricevuti, io }];
  assert.deepEqual(richiesta.j.club.donazioni, stato(true, 0));

  const corpo = { nick: destinatario.nick };
  async function rifiuto(token, status) {
    const r = await api("club-dona", token, corpo, "pt-BR");
    assert.equal(r.status, status);
    assert.deepEqual(Object.keys(r.j), ["errore"]);
    assert.ok(r.j.errore.trim());
    return r.j.errore;
  }
  await rifiuto(undefined, 401);
  await rifiuto(esterno.token, 404);
  await rifiuto(destinatario.token, 404);

  async function gettoniInPosta(utente, lingua) {
    const r = await api("regali", utente.token, undefined, lingua);
    assert.equal(r.status, 200);
    return r.j.regali.filter(({ gettoni }) => gettoni > 0);
  }
  assert.deepEqual(await gettoniInPosta(destinatario, "en"), []);
  for (const [i, donatore] of donatori.entries()) {
    const r = await api("club-dona", donatore.token, corpo, i === 2 ? "pt-BR" : "en");
    assert.equal(r.status, 200);
    assert.equal(r.j.donato, true);
    assert.equal(r.j.club.gettoni, 2);
    assert.deepEqual(r.j.club.donazioni, stato(false, i + 1));
  }

  const primoDonatore = donatori[0];
  const accesso = await api("entra", undefined, {
    chi: primoDonatore.nick, password: "password-lunga",
  }, "pt-BR");
  assert.equal(accesso.status, 200);
  assert.ok(accesso.j.token);
  assert.notEqual(accesso.j.token, primoDonatore.token);
  const erroreLimite = await rifiuto(accesso.j.token, 409);
  t.diagnostic("pt-BR, limite donazioni: " + erroreLimite);
  const dopo = await api("club", accesso.j.token, undefined, "pt-BR");
  assert.equal(dopo.status, 200);
  assert.equal(dopo.j.club.gettoni, 2);
  assert.deepEqual(dopo.j.club.donazioni, stato(false, 3));

  const posta = await gettoniInPosta(destinatario, "en");
  assert.deepEqual(posta.map(({ gettoni, monete }) => ({ gettoni, monete })),
    Array.from({ length: 3 }, () => ({ gettoni: 1, monete: 0 })));
  assert.equal(new Set(posta.map(({ id }) => id)).size, 3);
  assert.deepEqual(await gettoniInPosta(destinatario, "pt-BR"), posta);
  assert.deepEqual(await gettoniInPosta(esterno, "en"), []);
});
