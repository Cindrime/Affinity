import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Invito a un Club via HTTP: permessi e lista unica dopo un nuovo invio", async () => {
  const { chiama, giocatore } = crea();
  const capo = await giocatore("capoinvito");
  const socio = await giocatore("socioinvito");
  const destinatario = await giocatore("destinvito");
  const nome = "Club test inviti";
  const api = (via, token, corpo, lingua = "en") => chiama("/api/acc/" + via, {
    token, corpo, intestazioni: { "accept-language": lingua },
  });
  const creato = await api("club-crea", capo.token, { nome });
  assert.equal(creato.status, 200);
  assert.equal(creato.j.club.nome, nome);
  const ingresso = await api("club-entra", socio.token, { nome });
  assert.equal(ingresso.status, 200);
  assert.equal(ingresso.j.club.nome, nome);

  const invito = { nick: destinatario.nick };
  const rifiutato = await api("club-invita", socio.token, invito, "pt-BR");
  assert.equal(rifiutato.status, 403);
  assert.deepEqual(Object.keys(rifiutato.j), ["errore"]);
  assert.deepEqual((await api("club", destinatario.token)).j.inviti, []);

  async function verificaInvito(token, lingua) {
    const r = await api("club", token, undefined, lingua);
    assert.equal(r.status, 200);
    assert.equal(r.j.club, null);
    assert.deepEqual(r.j.inviti.map(({ club, da }) => ({ club, da })), [{ club: nome, da: capo.nick }]);
  }
  const inviato = await api("club-invita", capo.token, invito);
  assert.equal(inviato.status, 200);
  assert.equal(inviato.j.invitato, true);
  await verificaInvito(destinatario.token, "en");
  const posta = await api("regali", destinatario.token);
  assert.equal(posta.status, 200);
  assert.equal(posta.j.regali.filter(r => r.messaggio.includes(nome)).length, 1);

  const accesso = await api("entra", undefined, { chi: capo.nick, password: "password-lunga" });
  assert.equal(accesso.status, 200);
  assert.ok(accesso.j.token);
  assert.notEqual(accesso.j.token, capo.token);
  const reinvio = await api("club-invita", accesso.j.token, invito, "pt-BR");
  assert.equal(reinvio.status, 200);
  await verificaInvito(destinatario.token, "pt-BR");
});
