import test from "node:test";
import assert from "node:assert/strict";
import { ritornoPush, configRitorno } from "../eco/ritorno_push.js";
import { INTERRUTTORI } from "../eco/interruttori.js";
import { storage } from "./ambiente.mjs";

const GIORNO = 86400000;
// 14/12/2026 10:00 a Roma (09:00 UTC)
const ORA = Date.UTC(2026, 11, 14, 9, 0, 0);
const token = "a".repeat(64);

async function prepara(st, { id = "g1", assente = 5, fuso = "Europe/Rome", l = "it" } = {}) {
  await st.put("pt:" + token, { id, fuso, l, t: ORA - assente * GIORNO });
  await st.put("d:" + id, { quando: new Date(ORA - assente * GIORNO).toISOString(), dati: {} });
}
const finto = (esito = { ok: true }) => { const chiamate = []; return { chiamate, invia: async (...a) => { chiamate.push(a); return esito; } }; };

test("Ritorno push: chi manca da 5 giorni riceve una notifica nella sua lingua, una sola", async () => {
  const st = storage(); await prepara(st, { l: "de" });
  const f = finto();
  const r = await ritornoPush(st, { ora: ORA, invia: f.invia });
  assert.equal(r.avvisati, 1);
  assert.equal(f.chiamate.length, 1);
  assert.equal(f.chiamate[0][0], token);
  assert.equal(f.chiamate[0][1], "Allusive");
  assert.match(f.chiamate[0][2], /Daily/);
  // lo stesso giorno e nei tre giorni dopo: niente
  await ritornoPush(st, { ora: ORA + 3600000, invia: f.invia });
  await ritornoPush(st, { ora: ORA + 2 * GIORNO, invia: f.invia });
  assert.equal(f.chiamate.length, 1);
  // dopo 3 giorni può arrivarne un'altra, con un testo diverso
  await ritornoPush(st, { ora: ORA + 3 * GIORNO, invia: f.invia });
  assert.equal(f.chiamate.length, 2);
  assert.notEqual(f.chiamate[0][2], f.chiamate[1][2]);
});

test("Ritorno push: niente se il giocatore è attivo da meno di 3 giorni, di notte o con interruttore spento", async () => {
  let st = storage(); await prepara(st, { assente: 2 });
  let f = finto();
  assert.equal((await ritornoPush(st, { ora: ORA, invia: f.invia })).avvisati, 0);
  st = storage(); await prepara(st);
  assert.equal((await ritornoPush(st, { ora: Date.UTC(2026, 11, 14, 1, 0, 0), invia: f.invia })).avvisati, 0); // 02:00 a Roma
  await st.put("cfg:ritorno-push:v1", { version: 1, attivo: false });
  assert.equal((await ritornoPush(st, { ora: ORA, invia: f.invia })).avvisati, 0);
  assert.equal(f.chiamate.length, 0);
});

test("Ritorno push: senza consegna la prenotazione torna libera; token scaduto viene tolto", async () => {
  const st = storage(); await prepara(st);
  let f = finto({ ok: false, rimuovi: true });
  assert.equal((await ritornoPush(st, { ora: ORA, invia: f.invia })).avvisati, 0);
  assert.equal(await st.get("pt:" + token), undefined);
  assert.equal(await st.get("ritorno-push:g1"), undefined);
});

test("Ritorno push: soglie regolabili e voce nel pannello accesa di default", async () => {
  const st = storage();
  assert.deepEqual(await configRitorno(st), { attivo: true, giorniAssenza: 3, giorniTraInvii: 3 });
  await st.put("cfg:ritorno-push:v1", { version: 1, giorniAssenza: 7 });
  assert.equal((await configRitorno(st)).giorniAssenza, 7);
  const v = INTERRUTTORI.find(i => i.id === "ritorno-push");
  assert.ok(v && v.predefinito === true && v.chiave === "cfg:ritorno-push:v1");
});
