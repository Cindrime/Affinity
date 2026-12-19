import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";
import { percorsi } from "../eco/percorsi.js";
import risposte from "../eco/risposte.js";

async function prepara() {
  const a = crea();
  const x = await a.giocatore("orione"), y = await a.giocatore("perseo"), z = await a.giocatore("vega");
  const api = (g, azione, corpo = {}) => a.chiama("/api/acc/" + azione, { token: g.token, corpo });
  for (const g of [x, z]) assert.equal((await api(g, "amico-aggiungi", { codice: y.nick })).status, 200);
  const invita = async g => {
    const { codice, creato } = (await api(g, "duello-invita", { nick: y.nick, amichevole: true })).j.duello;
    return { codice, creato };
  };
  return { api, invita, x, y, z };
}

test("Solo il mittente può annullare l'invito giusto, anche ripetendo la richiesta", async () => {
  const { api, invita, x, y, z } = await prepara();
  const invito = await invita(x), altro = await invita(z);
  const coda = (await api(x, "duello-classica-cerca")).j.duello;
  for (const g of [y, z]) assert.equal((await api(g, "duello-annulla", invito)).status, 403);
  await api(x, "duello-annulla", { ...invito, creato: invito.creato - 1 });
  assert.equal((await api(y, "duello-inviti")).j.inviti.length, 2);
  for (let i = 0; i < 2; i++) {
    assert.deepEqual(await api(x, "duello-annulla", invito), { status: 200, j: { ok: true } });
  }
  assert.deepEqual((await api(y, "duello-inviti")).j.inviti, [{ codice: altro.codice, da: z.nick }]);
  assert.equal((await api(y, "duello-entra", invito)).status, 410);
  assert.equal((await api(x, "duello-stato", invito)).j.duello.annullato, true);
  assert.equal((await api(z, "duello-classica-cerca")).j.duello.codice, coda.codice);
});

test("Annullare la rivincita impedisce di accettarla e conserva il duello concluso", async () => {
  const { api, x, y } = await prepara();
  const [primo, secondo] = percorsi.classica;
  const { codice } = (await api(x, "duello-classica-cerca", { enigma: primo })).j.duello;
  await api(y, "duello-classica-cerca", { enigma: primo });
  await api(x, "duello-mossa", { codice, risolta: true, parola: risposte[primo][0], tentativi: 1 });
  const richiesta = { codice, enigma: secondo };
  const ritorno = (await api(x, "duello-rivincita", richiesta)).j.duello;
  const invito = { codice: ritorno.codice };
  assert.equal((await api(x, "duello-annulla", invito)).status, 200);
  assert.equal((await api(y, "duello-entra", invito)).status, 410);
  assert.deepEqual((await api(y, "duello-inviti")).j.inviti, []);
  assert.equal((await api(x, "duello-stato", { codice })).j.duello.vincitore, x.nick);
  const nuovo = (await api(x, "duello-rivincita", richiesta)).j.duello;
  assert.notEqual(nuovo.codice, ritorno.codice);
  await api(x, "duello-annulla", invito);
  assert.equal((await api(y, "duello-rivincita", richiesta)).j.duello.codice, nuovo.codice);
  const inCorso = await api(y, "duello-entra", { codice: nuovo.codice });
  assert.deepEqual(inCorso.j.duello.serie, { io: 0, rivale: 1 });
});

test("Se l'invitato ha accettato, annullare restituisce la partita avviata", async () => {
  const { api, invita, x, y } = await prepara();
  const invito = await invita(x);
  assert.equal((await api(y, "duello-entra", invito)).status, 200);
  const d = (await api(x, "duello-annulla", invito)).j.duello;
  assert.equal(d.iniziato, true);
  assert.equal(d.avversario.nick, y.nick);
  assert.equal((await api(y, "duello-stato", invito)).j.duello.rifiutato, false);
});

test("Accettazione e annullamento simultanei concordano sullo stato finale", async () => {
  const { api, invita, x, y } = await prepara();
  const invito = await invita(x);
  const [entra, annulla] = await Promise.all([api(y, "duello-entra", invito), api(x, "duello-annulla", invito)]);
  const d = (await api(x, "duello-stato", invito)).j.duello;
  assert.equal(annulla.status, 200);
  assert.equal(entra.status, d.iniziato ? 200 : 410);
  assert.equal(!!annulla.j.duello?.iniziato, d.iniziato);
  assert.equal(!!d.annullato, !d.iniziato);
  assert.deepEqual((await api(y, "duello-inviti")).j.inviti, []);
});

test("Annullare un invito classificato impedisce anche l'ingresso col codice", async () => {
  const { api, x, y } = await prepara();
  const { codice } = (await api(x, "duello-invita", { nick: y.nick })).j.duello;
  assert.equal((await api(x, "duello-annulla", { codice })).status, 200);
  assert.equal((await api(y, "duello-entra", { codice })).status, 410);
  assert.deepEqual((await api(y, "duello-inviti")).j.inviti, []);
});
