import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Cedere la guida del Club aggiorna i ruoli e conserva il nuovo capo dopo il reinvio", async () => {
  const { chiama, giocatore } = crea();
  const fondatore = await giocatore("capocedente");
  const successore = await giocatore("caposubentro");
  const socio = await giocatore("sociocessione");
  const nome = "Club prova cessione";
  const api = (rotta, token, corpo, lingua = "en") => chiama("/api/acc/" + rotta, {
    token, corpo, intestazioni: { "accept-language": lingua },
  });

  async function club(token, lingua) {
    const risposta = await api("club", token, undefined, lingua);
    assert.equal(risposta.status, 200);
    assert.equal(risposta.j.club.nome, nome);
    return risposta.j.club;
  }

  const creato = await api("club-crea", fondatore.token, { nome });
  assert.equal(creato.status, 200);
  assert.equal(creato.j.club.ruolo, "capo");
  for (const persona of [successore, socio]) {
    const ingresso = await api("club-entra", persona.token, { nome });
    assert.equal(ingresso.status, 200);
    assert.equal(ingresso.j.club.ruolo, "membro");
  }
  const corpo = { nick: successore.nick };
  const negata = await api("club-cedi", socio.token, corpo, "pt-BR");
  assert.equal(negata.status, 403);
  assert.deepEqual(Object.keys(negata.j), ["errore"]);
  assert.equal((await club(fondatore.token, "en")).ruolo, "capo");

  const accesso = await api("entra", undefined, {
    chi: fondatore.nick, password: "password-lunga",
  }, "pt-BR");
  assert.equal(accesso.status, 200);
  assert.ok(accesso.j.token);
  assert.notEqual(accesso.j.token, fondatore.token);

  const ceduta = await api("club-cedi", fondatore.token, corpo);
  assert.equal(ceduta.status, 200);
  assert.equal(ceduta.j.club.ruolo, "vice");
  assert.equal((await club(successore.token, "pt-BR")).ruolo, "capo");

  const ripetuta = await api("club-cedi", accesso.j.token, corpo, "pt-BR");
  assert.equal(ripetuta.status, 403);
  assert.deepEqual(Object.keys(ripetuta.j), ["errore"]);
  const dopo = await club(accesso.j.token, "pt-BR");
  assert.equal(dopo.ruolo, "vice");
  assert.deepEqual(Object.fromEntries(dopo.membri.map(({ nick, ruolo }) => [nick, ruolo])), {
    [fondatore.nick]: "vice",
    [successore.nick]: "capo",
    [socio.nick]: "membro",
  });
  assert.deepEqual(dopo.diario, ceduta.j.club.diario);
});
