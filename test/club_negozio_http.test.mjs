import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("Negozio del Club: il socio acquista un oggetto solo una volta", async () => {
  const { U, chiama, giocatore } = crea();
  const capo = await giocatore("caponegozio");
  const socio = await giocatore("socionegozio");
  const esterno = await giocatore("ospitenegozio");
  const nome = "Luce del Porto";
  const oggetto = "titolo_club";
  const api = (rotta, utente, corpo, lingua = "en") => chiama("/api/acc/" + rotta, {
    token: utente?.token, corpo, intestazioni: { "accept-language": lingua },
  });
  const compra = (utente, articolo, lingua) =>
    api("club-negozio", utente, { oggetto: articolo }, lingua);
  const errore = (risposta, stato, messaggio) => {
    assert.equal(risposta.status, stato);
    assert.deepEqual(Object.keys(risposta.j), ["errore"]);
    if (messaggio) assert.equal(risposta.j.errore, messaggio);
  };
  const vista = async (utente, lingua) => {
    const risposta = await api("club", utente, undefined, lingua);
    assert.equal(risposta.status, 200);
    return { gettoni: risposta.j.club.gettoni, acquisti: risposta.j.club.acquisti };
  };

  assert.equal((await api("club-crea", capo, { nome })).status, 200);
  assert.equal((await api("club-entra", socio, { nome })).status, 200);
  await U.ctx.storage.put("gc:" + socio.id, 45);
  const ingresso = await api("entra", null, { chi: socio.nick, password: "password-lunga" }, "pt-BR");
  assert.equal(ingresso.status, 200);
  const secondaSessione = { token: ingresso.j.token };
  assert.notEqual(secondaSessione.token, socio.token);

  errore(await compra(null, oggetto), 401);
  errore(await compra(esterno, oggetto), 404);
  errore(await compra(socio, "inesistente"), 400, "Oggetto sconosciuto.");
  errore(await compra(secondaSessione, "cornice_stemma", "pt-BR"), 400, "Servono 60 gettoni club.");
  assert.deepEqual(await vista(socio), { gettoni: 45, acquisti: [] });

  const acquisto = await compra(socio, oggetto);
  assert.equal(acquisto.status, 200);
  assert.equal(acquisto.j.ok, true);
  const dopo = { gettoni: 15, acquisti: [oggetto] };
  assert.deepEqual(await vista(secondaSessione, "pt-BR"), dopo);
  errore(await compra(secondaSessione, oggetto, "pt-BR"), 409, "Lo hai già.");
  assert.deepEqual(await vista(socio), dopo);
  assert.deepEqual(await vista(capo), { gettoni: 0, acquisti: [] });
});
