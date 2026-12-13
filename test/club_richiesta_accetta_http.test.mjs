import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Accettare una richiesta al Club inserisce un solo membro e lascia in attesa le altre", async () => {
  const { chiama, giocatore } = crea();
  const capo = await giocatore("capoaccetta");
  const membro = await giocatore("membroaccetta");
  const candidato = await giocatore("nuovoaccetta");
  const inAttesa = await giocatore("attesaaccetta");
  const nome = "Club prove ingresso";
  const api = (rotta, token, corpo, lingua = "en") => chiama("/api/acc/" + rotta, {
    token, corpo, intestazioni: { "accept-language": lingua },
  });

  assert.equal((await api("club-crea", capo.token, { nome })).status, 200);
  const ingresso = await api("club-entra", membro.token, { nome });
  assert.equal(ingresso.status, 200);
  assert.equal(ingresso.j.club.ruolo, "membro");
  const chiuso = await api("club-modifica", capo.token, { aperto: false });
  assert.equal(chiuso.status, 200);
  assert.equal(chiuso.j.club.aperto, false);
  for (const giocatoreInAttesa of [candidato, inAttesa]) {
    const richiesta = await api("club-entra", giocatoreInAttesa.token, { nome });
    assert.equal(richiesta.status, 200);
    assert.equal(richiesta.j.richiesta, true);
    assert.equal(richiesta.j.club, null);
  }

  const corpo = { nick: candidato.nick };
  const rifiutata = await api("club-accetta", membro.token, corpo, "pt-BR");
  assert.equal(rifiutata.status, 403);
  assert.deepEqual(Object.keys(rifiutata.j), ["errore"]);

  async function vista(token, lingua) {
    const risposta = await api("club", token, undefined, lingua);
    assert.equal(risposta.status, 200);
    return risposta.j.club;
  }
  const richieste = (club) => club.richieste.map(({ nick }) => nick);
  assert.deepEqual(richieste(await vista(capo.token, "en")), [candidato.nick, inAttesa.nick]);
  assert.equal(await vista(candidato.token, "en"), null);

  const accettata = await api("club-accetta", capo.token, { nick: candidato.nick.toUpperCase() });
  assert.equal(accettata.status, 200);
  assert.equal(accettata.j.ok, true);
  assert.deepEqual(richieste(accettata.j.club), [inAttesa.nick]);
  const clubDelCandidato = await vista(candidato.token, "en");
  assert.equal(clubDelCandidato.nome, nome);
  assert.equal(clubDelCandidato.ruolo, "membro");
  assert.equal(await vista(inAttesa.token, "en"), null);

  const accesso = await api("entra", undefined, { chi: capo.nick, password: "password-lunga" }, "pt-BR");
  assert.equal(accesso.status, 200);
  assert.ok(accesso.j.token);
  assert.notEqual(accesso.j.token, capo.token);
  const ripetuta = await api("club-accetta", accesso.j.token, corpo, "pt-BR");
  assert.equal(ripetuta.status, 404);
  assert.deepEqual(Object.keys(ripetuta.j), ["errore"]);

  const clubDopo = await vista(accesso.j.token, "pt-BR");
  assert.deepEqual(richieste(clubDopo), [inAttesa.nick]);
  assert.equal(clubDopo.membri.filter(({ nick }) => nick === candidato.nick).length, 1);
  const posta = await api("regali", candidato.token);
  assert.equal(posta.status, 200);
  assert.equal(posta.j.regali.filter(({ messaggio }) => messaggio.includes("Sei stato accettato nel club")).length, 1);
  assert.deepEqual(posta.j.regali.filter(({ monete }) => monete > 0).map(({ monete }) => monete), [50]);
});
