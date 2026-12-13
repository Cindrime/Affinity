import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("Forziere del club via HTTP: permessi, costo e Posta dopo un solo acquisto", async (t) => {
  const { U, chiama, giocatore } = crea();
  const capo = await giocatore("cassacapo");
  const socio = await giocatore("cassasocio");
  const esterno = await giocatore("cassaesterno");
  const api = (rotta, token, corpo, lingua = "en") => chiama("/api/acc/" + rotta, {
    token, corpo, intestazioni: { "accept-language": lingua },
  });
  const azione = { azione: "forziere" };
  const nome = "Club prova cassa";
  const creazione = await api("club-crea", capo.token, { nome });
  assert.equal(creazione.status, 200);
  const ingresso = await api("club-entra", socio.token, { nome });
  assert.equal(ingresso.status, 200);
  assert.equal(ingresso.j.club.cassa, 0);

  async function verificaErrore(token, status) {
    const r = await api("club-cassa", token, azione, "pt-BR");
    assert.equal(r.status, status);
    assert.deepEqual(Object.keys(r.j), ["errore"]);
    assert.ok(r.j.errore.trim());
    return r.j.errore;
  }

  await verificaErrore(undefined, 401);
  await verificaErrore(esterno.token, 404);
  const insufficiente = await verificaErrore(capo.token, 400);
  assert.match(insufficiente, /20/);
  t.diagnostic("pt-BR, cassa insufficiente: " + insufficiente);

  const st = U.ctx.storage;
  const chiaveClub = "cl:" + nome.toLowerCase();
  const club = await st.get(chiaveClub);
  // Prepara esattamente il costo del forziere per due membri.
  await st.put(chiaveClub, { ...club, cassa: 20 });
  const vietato = await verificaErrore(socio.token, 403);
  t.diagnostic("pt-BR, membro senza ruolo di gestione: " + vietato);
  const prima = await api("club", capo.token);
  assert.equal(prima.status, 200);
  assert.equal(prima.j.club.cassa, 20);
  assert.deepEqual(prima.j.club.diario, ingresso.j.club.diario);

  const premiForziere = async (token, lingua) => {
    const posta = await api("regali", token, undefined, lingua);
    assert.equal(posta.status, 200);
    return posta.j.regali.filter((r) => r.monete === 10 && r.messaggio.includes(nome));
  };
  for (const giocatore of [capo, socio, esterno]) {
    assert.deepEqual(await premiForziere(giocatore.token, "en"), []);
  }

  const secondoAccesso = await api("entra", undefined, {
    chi: capo.nick, password: "password-lunga",
  }, "pt-BR");
  assert.equal(secondoAccesso.status, 200);
  const altroToken = secondoAccesso.j.token;
  assert.ok(altroToken);
  assert.notEqual(altroToken, capo.token);

  const acquisto = await api("club-cassa", capo.token, azione);
  assert.equal(acquisto.status, 200);
  assert.equal(acquisto.j.club.cassa, 0);
  assert.equal(acquisto.j.club.diario.length, prima.j.club.diario.length + 1);
  await verificaErrore(altroToken, 400);
  const rilettura = await api("club", altroToken, undefined, "pt-BR");
  assert.equal(rilettura.status, 200);
  assert.equal(rilettura.j.club.cassa, 0);
  assert.deepEqual(rilettura.j.club.diario, acquisto.j.club.diario);

  const postaCapo = await premiForziere(capo.token, "en");
  assert.equal(postaCapo.length, 1);
  assert.equal((await premiForziere(socio.token, "pt-BR")).length, 1);
  assert.deepEqual(await premiForziere(altroToken, "pt-BR"), postaCapo);
  assert.deepEqual(await premiForziere(esterno.token, "en"), []);
});
