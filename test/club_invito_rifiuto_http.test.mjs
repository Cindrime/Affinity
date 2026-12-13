import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Rifiutare un invito al Club lascia intatti gli altri inviti, anche da una seconda sessione", async () => {
  const { chiama, giocatore } = crea();
  const primoCapo = await giocatore("caporifiutouno");
  const secondoCapo = await giocatore("caporifiutodue");
  const destinatario = await giocatore("destinorifiuto");
  const altroDestinatario = await giocatore("altrorifiuto");
  const primoClub = "Club prova rifiuto";
  const secondoClub = "Club prova conferma";
  const api = (rotta, token, corpo, lingua = "en") => chiama("/api/acc/" + rotta, {
    token, corpo, intestazioni: { "accept-language": lingua },
  });

  for (const [capo, nome] of [[primoCapo, primoClub], [secondoCapo, secondoClub]]) {
    const creato = await api("club-crea", capo.token, { nome });
    assert.equal(creato.status, 200);
    assert.equal(creato.j.club.nome, nome);
  }
  for (const [capo, invitato] of [[primoCapo, destinatario], [secondoCapo, destinatario], [primoCapo, altroDestinatario]]) {
    const inviato = await api("club-invita", capo.token, { nick: invitato.nick });
    assert.equal(inviato.status, 200);
    assert.equal(inviato.j.invitato, true);
  }

  const accesso = await api("entra", undefined, { chi: destinatario.nick, password: "password-lunga" }, "pt-BR");
  assert.equal(accesso.status, 200);
  const secondoToken = accesso.j.token;
  assert.ok(secondoToken);
  assert.notEqual(secondoToken, destinatario.token);

  async function inviti(token, lingua) {
    const risposta = await api("club", token, undefined, lingua);
    assert.equal(risposta.status, 200);
    assert.equal(risposta.j.club, null);
    return risposta.j.inviti.map(({ club, da }) => ({ club, da }));
  }
  const primoInvito = { club: primoClub, da: primoCapo.nick };
  const secondoInvito = { club: secondoClub, da: secondoCapo.nick };
  assert.deepEqual(await inviti(destinatario.token, "en"), [primoInvito, secondoInvito]);
  assert.deepEqual(await inviti(altroDestinatario.token, "en"), [primoInvito]);

  const corpo = { nome: primoClub.toUpperCase() };
  const anonimo = await api("club-inviti-rifiuta", undefined, corpo);
  assert.equal(anonimo.status, 401);
  assert.deepEqual(Object.keys(anonimo.j), ["errore"]);

  const vuoto = await api("club-inviti-rifiuta", destinatario.token, {});
  assert.equal(vuoto.status, 200);
  assert.deepEqual(await inviti(secondoToken, "pt-BR"), [primoInvito, secondoInvito]);

  const rifiuto = await api("club-inviti-rifiuta", destinatario.token, corpo);
  assert.equal(rifiuto.status, 200);
  assert.equal(rifiuto.j.ok, true);
  assert.deepEqual(await inviti(secondoToken, "pt-BR"), [secondoInvito]);

  const ripetuto = await api("club-inviti-rifiuta", secondoToken, { nome: primoClub }, "pt-BR");
  assert.equal(ripetuto.status, 200);
  assert.equal(ripetuto.j.ok, true);
  assert.deepEqual(await inviti(destinatario.token, "en"), [secondoInvito]);
  assert.deepEqual(await inviti(altroDestinatario.token, "en"), [primoInvito]);
});
