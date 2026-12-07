// Admin «Segnalati» (dicembre 2026): con le segnalazioni arrivano anche l'enigma, i voti e i numeri delle partite.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("segnalazioni: per ogni enigma la versione sul server, i 👍/👎 e le partite", async () => {
  const a = crea();
  const ad = await a.giocatore("capo", { admin: true });
  const st = a.R.ctx.storage;
  await st.put("sg:aehtra-41:3", { enigma: "aehtra-41", indizio: 3, testo: "Gira la testa.", n: 2, lingue: { it: 1, en: 1 } });
  await st.put("sg:gen-abc:2", { enigma: "gen-abc", indizio: 2, testo: "Si usa nelle registrazioni.", n: 1, parola: "microfono" });
  await st.put("q:000000041", { id: "aehtra-41", parola: "girasole", indizi: ["a", "b", "Gira la testa.", "d", "e"], stato: "ok" });
  await st.put("ev:aehtra-41", { id: "aehtra-41", parola: "girasole", tsu: 4, tgiu: 1 });
  await st.put("pd:girasole", { g: 10, v: 8, i: 21, t: 30 });
  await st.put("pd:microfono", { g: 4, v: 2, i: 7, t: 9 });

  const r = await a.chiama("/api/gestione/segnalazioni", { token: ad.token });
  assert.equal(r.status, 200);
  assert.equal(r.j.segnalazioni.length, 2);
  const g = r.j.enigmi["aehtra-41"];
  assert.equal(g.parola, "girasole");
  assert.equal(g.origine, "mira");
  assert.equal(g.indizi.length, 5);
  assert.deepEqual(g.voti, { su: 4, giu: 1 });
  assert.deepEqual(g.partite, { giocate: 10, vinte: 8, indizi: 2.1 });
  // enigma del catalogo mai toccato: niente versione sul server, ma i numeri arrivano dalla parola della segnalazione
  const m = r.j.enigmi["gen-abc"];
  assert.equal(m.indizi, undefined);
  assert.deepEqual(m.partite, { giocate: 4, vinte: 2, indizi: 1.8 });
});

test("segnala più indizi insieme: solo quelli vanno in revisione, ognuno col suo motivo", async () => {
  const a = crea();
  const ad = await a.giocatore("capo", { admin: true });
  const st = a.R.ctx.storage;
  await st.put("q:000000041", { id: "aehtra-41", parola: "girasole", indizi: ["a", "b", "c", "d", "e"], stato: "ok" });
  const r = await a.chiama("/api/gestione/segnala", { token: ad.token, corpo: { id: "aehtra-41", indizi: [{ indice: 1, motivo: "troppo vago" }, { indice: 3, motivo: "rivela la parola" }] } });
  assert.equal(r.status, 200, JSON.stringify(r.j));
  const v = await st.get("q:000000041");
  assert.equal(v.stato, "revisione");
  assert.deepEqual(v.segnalati.map((x) => [x.indice, x.motivo]), [[1, "troppo vago"], [3, "rivela la parola"]]);
  assert.deepEqual(v.indizi, ["a", "b", "c", "d", "e"]);
  // catalogo: stessa cosa, l'enigma arriva dal telefono
  const c = await a.chiama("/api/gestione/catalogo-segnala", { token: ad.token, corpo: { enigma: { id: "gen-x", parola: "faro", indizi: ["1", "2", "3", "4", "5"] }, indizi: [{ indice: 0, motivo: "troppo facile" }, { indice: 4, motivo: "sbagliato" }] } });
  assert.equal(c.status, 200, JSON.stringify(c.j));
  const cb = await st.get("cb:gen-x");
  assert.deepEqual(cb.segnalati.map((x) => x.indice), [0, 4]);
  // indice fuori posto: rifiutato
  const no = await a.chiama("/api/gestione/segnala", { token: ad.token, corpo: { id: "aehtra-41", indizi: [{ indice: 9, motivo: "boh boh" }] } });
  assert.equal(no.status, 400);
});
