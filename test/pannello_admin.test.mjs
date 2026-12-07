// Pannello admin più comodo (dicembre 2026): numerini sulle voci della home e registro delle azioni.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

const pausa = () => new Promise((r) => setTimeout(r, 20));

test("numerini: conta gli enigmi in attesa, le segnalazioni e gli errori nuovi; solo per admin", async () => {
  const a = crea();
  const ad = await a.giocatore("capo", { admin: true });
  const g = await a.giocatore("mario");
  await a.enigmi(3, { stato: "nuovo" });
  await a.enigmi(2, { da: 50, stato: "ok" });
  const st = a.R.ctx.storage;
  await st.put("sg:x1", { n: 2, parola: "faro" });
  await st.put("err:a", { msg: "vecchio", ultimo: "2026-01-01T00:00:00Z" });
  await st.put("err:b", { msg: "nuovo", ultimo: "2099-01-01T00:00:00Z" });

  assert.equal((await a.chiama("/api/gestione/numerini", { token: g.token })).status, 403);
  const r = await a.chiama("/api/gestione/numerini?errori_dal=2026-06-01T00:00:00Z", { token: ad.token });
  assert.equal(r.status, 200);
  assert.equal(r.j.enigmi, 3);
  assert.equal(r.j.segnalati, 1);
  assert.equal(r.j.errori, 1);
  assert.equal(r.j.categorie, 0);
  assert.equal(r.j.problemi, 0);
});

test("registro: le azioni andate a buon fine si registrano con chi e quando, quelle fallite no", async () => {
  const a = crea();
  const ad = await a.giocatore("capo", { admin: true });
  const [id] = await a.enigmi(1, { stato: "nuovo" });
  assert.equal((await a.chiama("/api/gestione/enigma", { token: ad.token, corpo: { id, stato: "ok" } })).status, 200);
  await a.chiama("/api/gestione/enigma", { token: ad.token, corpo: { id: "aehtra-999", stato: "ok" } }); // non esiste
  await a.chiama("/api/gestione/regalo", { token: ad.token, corpo: { nick: "capo", monete: 50 } });
  await pausa();
  const r = await a.chiama("/api/gestione/registro", { token: ad.token });
  assert.equal(r.status, 200);
  const frasi = r.j.azioni.map((x) => x.azione);
  assert.deepEqual(frasi, ["regalo a @capo (50 monete)", "enigma " + id + " approvato"]);
  assert.equal(r.j.azioni[0].chi, "capo");
  assert.ok(r.j.azioni[0].quando > 0);
  const n = await a.chiama("/api/gestione/numerini", { token: ad.token });
  assert.equal(n.j.ultimaAzione.azione, "regalo a @capo (50 monete)");
});
