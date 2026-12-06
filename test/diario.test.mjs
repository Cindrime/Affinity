// Diario di Surrexi scritto dal Worker da solo (6/12/2026).
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

const DOMENICA_SERA = Date.parse("2026-12-06T18:30:00Z"); // 19:30 a Roma
const DOMENICA_MATTINA = Date.parse("2026-12-06T08:00:00Z");

test("diario: non scrive prima della domenica sera, poi una sola pagina a settimana", async () => {
  const chiamate = [];
  const a = crea({ AI: { run: async (m) => { chiamate.push(m); return { response: '{"titolo":"Le parole ostinate","testo":"Questa settimana ho imparato che alcune parole si nascondono meglio di altre, e che voi non vi arrendete mai davanti a un indizio difficile."}' }; } } });
  assert.equal((await a.R.diarioAutomatico(DOMENICA_MATTINA)).scritto, false);
  const r = await a.R.diarioAutomatico(DOMENICA_SERA);
  assert.deepEqual(r, { scritto: true, fonte: "modello" });
  assert.equal((await a.R.diarioAutomatico(DOMENICA_SERA + 900000)).scritto, false, "la seconda volta c'è già");
  assert.equal(chiamate.length, 1);
  const p = await a.chiama("/api/diario");
  assert.equal(p.j.pagine.length, 1);
  assert.equal(p.j.pagine[0].titolo, "Le parole ostinate");
});

test("diario: se l'AI manca o scrive male, pagina semplice coi dati", async () => {
  const a = crea({ AI: { run: async () => ({ response: "non è json" }) } });
  await a.R.ctx.storage.put("mw:" + (await a.R.datiDiario()).settimana, 42);
  const r = await a.R.diarioAutomatico(DOMENICA_SERA);
  assert.deepEqual(r, { scritto: true, fonte: "semplice" });
  const p = (await a.chiama("/api/diario")).j.pagine[0];
  assert.match(p.testo, /42 parole/);
  const b = crea();
  assert.equal((await b.R.diarioAutomatico(DOMENICA_SERA)).fonte, "semplice");
});
