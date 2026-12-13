import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Il capo può nominare e revocare un vice del Club da due sessioni", async () => {
  const { chiama, giocatore } = crea();
  const capo = await giocatore("caponomina");
  const candidato = await giocatore("candidatonum");
  const socio = await giocatore("socionomina");
  const nome = "Club prova vice";

  const api = (rotta, token, corpo, lingua = "en") => chiama("/api/acc/" + rotta, {
    token, corpo, intestazioni: { "accept-language": lingua },
  });
  async function club(giocatore, lingua) {
    const risposta = await api("club", giocatore.token, undefined, lingua);
    assert.equal(risposta.status, 200);
    assert.equal(risposta.j.club.nome, nome);
    return risposta.j.club;
  }

  const fondato = await api("club-crea", capo.token, { nome });
  assert.equal(fondato.status, 200);
  assert.equal(fondato.j.club.ruolo, "capo");
  for (const persona of [candidato, socio]) {
    const ingresso = await api("club-entra", persona.token, { nome });
    assert.equal(ingresso.status, 200);
    assert.equal(ingresso.j.club.ruolo, "membro");
  }

  const nomina = { nick: candidato.nick };
  const negataAlSocio = await api("club-vice", socio.token, nomina);
  assert.equal(negataAlSocio.status, 403);
  assert.deepEqual(Object.keys(negataAlSocio.j), ["errore"]);
  assert.equal((await club(candidato, "en")).ruolo, "membro");

  const promozione = await api("club-vice", capo.token, nomina);
  assert.equal(promozione.status, 200);
  assert.equal((await club(candidato, "pt-BR")).ruolo, "vice");
  const negataAlVice = await api("club-vice", candidato.token, { nick: socio.nick }, "pt-BR");
  assert.equal(negataAlVice.status, 403);
  assert.deepEqual(Object.keys(negataAlVice.j), ["errore"]);
  assert.equal((await club(socio, "pt-BR")).ruolo, "membro");

  const secondoAccesso = await api("entra", undefined, {
    chi: capo.nick, password: "password-lunga",
  }, "pt-BR");
  assert.equal(secondoAccesso.status, 200);
  assert.ok(secondoAccesso.j.token);
  assert.notEqual(secondoAccesso.j.token, capo.token);

  const revoca = await api("club-vice", secondoAccesso.j.token, nomina, "pt-BR");
  assert.equal(revoca.status, 200);
  assert.equal((await club(candidato, "pt-BR")).ruolo, "membro");
  const stato = await club(capo, "en");
  assert.equal(stato.ruolo, "capo");
  assert.deepEqual(stato.membri.map(({ nick }) => nick).sort(), [capo.nick, candidato.nick, socio.nick].sort());
});
