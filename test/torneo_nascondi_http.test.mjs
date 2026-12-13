import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Togli dall'elenco via HTTP vale per il proprio account anche su due sessioni", async () => {
  const { chiama, giocatore, U } = crea();
  const fondatore = await giocatore("foundertest");
  const iscritto = await giocatore("membertest");
  const secondaSessione = await chiama("/api/acc/entra", {
    corpo: { chi: fondatore.nick, password: "password-lunga" },
  });
  assert.equal(secondaSessione.status, 200);
  assert.equal(secondaSessione.j.profilo.id, fondatore.id);
  const altroToken = secondaSessione.j.token;
  assert.ok(altroToken);
  assert.notEqual(altroToken, fondatore.token);

  const id = "torneoannullatotest";
  const torneo = {
    id,
    stato: "annullato",
    creatore: fondatore.id,
    visibilita: "party",
    formato: "punteggio",
    capienza: 8,
    iscritti: [fondatore, iscritto].map(({ id, nick }) => ({ id, nick })),
    eventi: [],
    premiPrevisti: [],
    enigmi: [],
    manche: [],
    mosse: {},
  };
  const st = U.ctx.storage;
  await st.put("tr:" + id, torneo);
  await st.put("trm:" + fondatore.id + ":" + id, 1);
  await st.put("trm:" + iscritto.id + ":" + id, 1);

  const lingua = (valore) => ({ "accept-language": valore });
  async function lista(token, valore) {
    const risposta = await chiama("/api/acc/tornei", { token, intestazioni: lingua(valore) });
    assert.equal(risposta.status, 200);
    return risposta.j.tornei.map((t) => t.id);
  }
  const rotta = "/api/acc/torneo-nascondi";
  const senzaSessione = await chiama(rotta, { corpo: { id }, intestazioni: lingua("pt-BR") });
  assert.equal(senzaSessione.status, 401);
  assert.deepEqual(Object.keys(senzaSessione.j), ["errore"]);
  assert.ok(senzaSessione.j.errore);
  assert.deepEqual(await lista(fondatore.token, "en"), [id]);

  const senzaId = await chiama(rotta, { token: fondatore.token, corpo: {}, intestazioni: lingua("en") });
  assert.equal(senzaId.status, 404);
  assert.deepEqual(Object.keys(senzaId.j), ["errore"]);
  const metodoErrato = await chiama(rotta, { token: fondatore.token, intestazioni: lingua("en") });
  assert.equal(metodoErrato.status, 405);
  assert.deepEqual(Object.keys(metodoErrato.j), ["errore"]);
  assert.deepEqual(await lista(altroToken, "pt-BR"), [id]);

  for (const [token, valore] of [[fondatore.token, "en"], [altroToken, "pt-BR"]]) {
    const risposta = await chiama(rotta, { token, corpo: { id }, intestazioni: lingua(valore) });
    assert.deepEqual(risposta, { status: 200, j: { ok: true } });
    assert.deepEqual(await lista(altroToken, "pt-BR"), []);
    assert.deepEqual(await lista(iscritto.token, "en"), [id]);
  }
  assert.deepEqual(await lista(fondatore.token, "en"), []);
  assert.deepEqual(await st.get("tr:" + id), torneo);
});
