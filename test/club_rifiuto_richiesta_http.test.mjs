import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Il rifiuto di una richiesta al Club la rimuove senza iscrizione o premio", async () => {
  const { chiama, giocatore } = crea();
  const capo = await giocatore("caporifiuto");
  const membro = await giocatore("sociorifiuto");
  const candidato = await giocatore("candidatorifiuto");
  const inAttesa = await giocatore("secondorifiuto");
  const nome = "Club prove rifiuto";

  const api = (rotta, token, corpo, lingua = "en") => chiama("/api/acc/" + rotta, {
    token, corpo, intestazioni: { "accept-language": lingua },
  });
  const richieste = (club) => club.richieste.map(({ nick }) => nick);
  const membri = (club) => club.membri.map(({ nick }) => nick);

  assert.equal((await api("club-crea", capo.token, { nome })).status, 200);
  assert.equal((await api("club-entra", membro.token, { nome })).j.club.ruolo, "membro");
  assert.equal((await api("club-modifica", capo.token, { aperto: false })).j.club.aperto, false);
  for (const giocatoreInAttesa of [candidato, inAttesa]) {
    const domanda = await api("club-entra", giocatoreInAttesa.token, { nome });
    assert.equal(domanda.status, 200);
    assert.equal(domanda.j.richiesta, true);
  }
  const postaPrima = await api("regali", candidato.token);
  assert.equal(postaPrima.status, 200);

  const domanda = { nick: candidato.nick };
  const negato = await api("club-rifiuta", membro.token, domanda);
  assert.equal(negato.status, 403);
  assert.deepEqual(Object.keys(negato.j), ["errore"]);
  const prima = await api("club", capo.token);
  assert.equal(prima.status, 200);
  assert.deepEqual(richieste(prima.j.club), [candidato.nick, inAttesa.nick]);

  const respinta = await api("club-rifiuta", capo.token, { nick: candidato.nick.toUpperCase() });
  assert.equal(respinta.status, 200);
  assert.equal(respinta.j.ok, true);
  assert.deepEqual(richieste(respinta.j.club), [inAttesa.nick]);
  assert.deepEqual(membri(respinta.j.club), membri(prima.j.club));

  const accesso = await api("entra", undefined, { chi: capo.nick, password: "password-lunga" }, "pt-BR");
  assert.equal(accesso.status, 200);
  assert.ok(accesso.j.token);
  assert.notEqual(accesso.j.token, capo.token);
  const reinvio = await api("club-rifiuta", accesso.j.token, domanda, "pt-BR");
  assert.equal(reinvio.status, 404);
  assert.deepEqual(Object.keys(reinvio.j), ["errore"]);
  const dopo = await api("club", accesso.j.token, undefined, "pt-BR");
  assert.equal(dopo.status, 200);
  assert.deepEqual(richieste(dopo.j.club), [inAttesa.nick]);
  assert.deepEqual(membri(dopo.j.club), membri(prima.j.club));

  const clubDelCandidato = await api("club", candidato.token);
  assert.equal(clubDelCandidato.status, 200);
  assert.equal(clubDelCandidato.j.club, null);
  assert.deepEqual(await api("regali", candidato.token), postaPrima);
});
