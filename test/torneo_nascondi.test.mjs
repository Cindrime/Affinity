// «Togli dall'elenco»: un torneo annullato sparisce solo dalla lista di chi lo toglie; non si tolgono quelli aperti.
import { test } from "node:test";
import assert from "node:assert/strict";
import { storage } from "./ambiente.mjs";
import * as U from "../eco/utenti.js";

const t = (stato) => ({ id: "t1", stato, creatore: "u1", visibilita: "party", formato: "punteggio", capienza: 8, iscritti: [{ id: "u1", nick: "a" }, { id: "u2", nick: "b" }], eventi: [], premiPrevisti: [], enigmi: [], manche: [], mosse: {} });
const cx = (st, uid) => ({ st, uid, nick: uid, ora: Date.now(), rac: async () => ({}) });
const lista = async (st, uid) => (await U.tornei(cx(st, uid)).then((r) => r.json())).tornei.map((x) => x.id);

test("torneo annullato: lo tolgo io, l'altro giocatore lo vede ancora", async () => {
  const st = storage();
  await st.put("tr:t1", t("annullato")); await st.put("trAttivi", ["t1"]);
  await st.put("trm:u1:t1", 1); await st.put("trm:u2:t1", 1);
  assert.equal((await U.torneoNascondi(cx(st, "u1"), { id: "t1" })).status, 200);
  assert.deepEqual(await lista(st, "u1"), []);
  assert.deepEqual(await lista(st, "u2"), ["t1"]);
});

test("torneo aperto: non si toglie", async () => {
  const st = storage();
  await st.put("tr:t1", t("iscrizioni")); await st.put("trAttivi", ["t1"]);
  assert.equal((await U.torneoNascondi(cx(st, "u1"), { id: "t1" })).status, 409);
  assert.deepEqual(await lista(st, "u1"), ["t1"]);
});
