// Diario di Surrexi scritto dal Worker da solo (6/12/2026); da dicembre lo scrive Mira (cervello unico).
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { miraFinta } from "./mira-finta.mjs";

const DOMENICA_SERA = Date.parse("2026-12-06T18:30:00Z"); // 19:30 a Roma
const DOMENICA_MATTINA = Date.parse("2026-12-06T08:00:00Z");
const ULTIMO_GIRO = Date.parse("2026-12-06T22:45:00Z"); // 23:45 a Roma
const PAGINA = '{"titolo":"Le parole ostinate","testo":"Questa settimana ho imparato che alcune parole si nascondono meglio di altre, e che voi non vi arrendete mai davanti a un indizio difficile."}';

test("diario: non scrive prima della domenica sera, poi una sola pagina a settimana, scritta da Mira", async (t) => {
  const m = miraFinta(() => PAGINA); t.after(m.ripristina);
  const a = crea(m.env);
  assert.equal((await a.R.diarioAutomatico(DOMENICA_MATTINA)).scritto, false);
  const r = await a.R.diarioAutomatico(DOMENICA_SERA);
  assert.deepEqual(r, { scritto: true, fonte: "mira" });
  assert.equal((await a.R.diarioAutomatico(DOMENICA_SERA + 900000)).scritto, false, "la seconda volta c'è già");
  assert.equal(m.chiamate.length, 1);
  const p = await a.chiama("/api/diario");
  assert.equal(p.j.pagine.length, 1);
  assert.equal(p.j.pagine[0].titolo, "Le parole ostinate");
});

test("diario: con Mira spenta riprova ai giri dopo; all'ultimo giro della domenica pagina semplice coi dati", async (t) => {
  const m = miraFinta(() => PAGINA); t.after(m.ripristina);
  m.spegni();
  const a = crea(m.env);
  await a.R.ctx.storage.put("mw:" + (await a.R.datiDiario()).settimana, 42);
  assert.equal((await a.R.diarioAutomatico(DOMENICA_SERA)).scritto, false, "aspetta Mira");
  m.accendi();
  assert.deepEqual(await a.R.diarioAutomatico(DOMENICA_SERA + 900000), { scritto: true, fonte: "mira" });

  m.spegni();
  const b = crea(m.env);
  // Settimana ISO di ULTIMO_GIRO (6/12/2026), non quella di oggi: il test non dipende dalla data reale.
  await b.R.ctx.storage.put("mw:2026-49", 42);
  assert.deepEqual(await b.R.diarioAutomatico(ULTIMO_GIRO), { scritto: true, fonte: "semplice" });
  assert.match((await b.chiama("/api/diario")).j.pagine[0].testo, /42 parole/);
});

test("diario: se Mira scrive male, all'ultimo giro pagina semplice", async (t) => {
  const m = miraFinta(() => "non è json"); t.after(m.ripristina);
  const a = crea(m.env);
  assert.equal((await a.R.diarioAutomatico(DOMENICA_SERA)).scritto, false);
  assert.equal((await a.R.diarioAutomatico(ULTIMO_GIRO)).fonte, "semplice");
});
