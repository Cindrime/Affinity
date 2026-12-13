// Premio di accesso e cambio d'ora (dicembre 2026): la serie si conta a giorni di calendario di Roma,
// non togliendo 24 ore. Avvio:  node --import ./test/registra.mjs --test test/accesso_cambio_ora.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { giornoPrima } from "../eco/utenti.js";

const prepara = async (inizio) => {
  const a = crea();
  a.orologio.ora = Date.parse(inizio) - 3600000; // la sessione nasce poco prima della prova
  const admin = await a.giocatore("admin1", { admin: true });
  const g = await a.giocatore("ora_legale", { monete: 0 });
  assert.equal((await a.chiama("/api/gestione/economia", { token: admin.token, corpo: { scritture: true, conferma: "ATTIVA", nota: "prova" } })).status, 200);
  await a.chiama("/api/acc/economia-avvia", { token: g.token });
  const accesso = async () => {
    const r = await a.chiama("/api/acc/movimento", { token: g.token, corpo: { voce: "accesso", chiave: "k-" + Math.random().toString(36).slice(2) } });
    assert.equal(r.status, 200, JSON.stringify(r.j)); return r.j.monete;
  };
  return { a, accesso };
};

test("giornoPrima: giorni di calendario, anche a fine mese, anno bisestile e cambio d'ora", () => {
  assert.equal(giornoPrima("2027-03-29"), "2027-03-28");
  assert.equal(giornoPrima("2027-03-01"), "2027-02-28");
  assert.equal(giornoPrima("2028-03-01"), "2028-02-29");
  assert.equal(giornoPrima("2027-01-01"), "2026-12-31");
  assert.equal(giornoPrima("2027-11-01"), "2027-10-31");
});

test("ora legale: il giorno dopo il cambio, tra mezzanotte e l'una, il secondo giorno vale ancora 15", async () => {
  const { a, accesso } = await prepara("2027-03-28T09:00:00Z");
  a.orologio.ora = Date.parse("2027-03-28T09:00:00Z"); // domenica 28/3, 11:00 a Roma (ora legale dalle 02:00)
  assert.equal(await accesso(), 10);
  a.orologio.ora = Date.parse("2027-03-28T22:30:00Z"); // lunedì 29/3, 00:30 a Roma
  assert.equal(await accesso(), 15, "prima del fix: «adesso − 24 h» cadeva il 27/3 e la serie ripartiva da 10");
});

test("ora solare: la notte di 25 ore non spezza la serie", async () => {
  const { a, accesso } = await prepara("2027-10-30T22:10:00Z");
  a.orologio.ora = Date.parse("2027-10-30T22:10:00Z"); // domenica 31/10, 00:10 a Roma (ancora ora legale)
  assert.equal(await accesso(), 10);
  a.orologio.ora = Date.parse("2027-10-31T23:05:00Z"); // lunedì 1/11, 00:05 a Roma
  assert.equal(await accesso(), 15);
  a.orologio.ora = Date.parse("2027-11-02T22:59:00Z"); // martedì 2/11, 23:59 a Roma
  assert.equal(await accesso(), 20);
});

test("un giorno saltato fa ancora ripartire la serie da 10", async () => {
  const { a, accesso } = await prepara("2027-03-27T09:00:00Z");
  a.orologio.ora = Date.parse("2027-03-27T09:00:00Z");
  assert.equal(await accesso(), 10);
  a.orologio.ora = Date.parse("2027-03-29T09:00:00Z");
  assert.equal(await accesso(), 10);
});
