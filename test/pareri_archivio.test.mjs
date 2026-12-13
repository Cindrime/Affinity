// Pareri nel pannello admin: letto, archiviato, eliminato; archiviazione automatica regolabile.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

const ADM = { "x-admin": "segreto-di-prova" };

test("pareri: stati, archivio automatico, elimina con foto, conteggi su tutti", async () => {
  const a = crea();
  const admin = (corpo = {}) => a.chiama("/api/acc/admin-pareri", { corpo, intestazioni: ADM });
  for (const [i, stelle] of [5, 4, 2, 1].entries())
    await a.chiama("/api/acc/parere", { corpo: { stelle, testo: "parere " + i, foto: i === 0 ? "aGVsbG8=" : undefined, dispositivo: "d" + i }, intestazioni: { "cf-connecting-ip": "10.0.0." + i } });
  let r = await admin();
  assert.equal(r.j.totale, 4);
  assert.equal(r.j.nuovi, 4);
  assert.equal(r.j.giorniArchivio, 14);
  assert.deepEqual(r.j.conta, { 1: 1, 2: 1, 3: 0, 4: 1, 5: 1 });
  const [p5, p4, p2] = ["parere 0", "parere 1", "parere 2"].map((t) => r.j.pareri.find((x) => x.testo === t));

  // segna letto e archivia uno a uno
  r = await admin({ id: p5.id, stato: "letto" });
  assert.equal(r.j.nuovi, 3);
  assert.equal(r.j.letti, 1);
  r = await admin({ id: p4.id, stato: "archiviato" });
  assert.equal(r.j.archiviati, 1);
  // l'elenco principale non mostra gli archiviati, ma media e conteggi li contano ancora
  assert.equal(r.j.pareri.length, 3);
  assert.ok(!r.j.pareri.some((x) => x.id === p4.id));
  assert.equal(r.j.media, 3);
  assert.equal(r.j.totale, 4);
  const arch = await admin({ vista: "archiviati" });
  assert.deepEqual(arch.j.pareri.map((x) => x.id), [p4.id]);

  // archiviazione automatica: dopo 14 giorni il letto passa in archivio; il valore si regola
  r = await admin({ giorniArchivio: 3 });
  assert.equal(r.j.giorniArchivio, 3);
  a.orologio.ora += 4 * 86400000;
  r = await admin();
  assert.equal(r.j.letti, 0);
  assert.equal(r.j.archiviati, 2);
  assert.equal(r.j.nuovi, 2, "i da leggere non si archiviano mai da soli");
  r = await admin({ giorniArchivio: 0 });
  assert.equal(r.j.giorniArchivio, 3, "valori fuori dai limiti ignorati");

  // «Archivia tutti i letti»
  await admin({ id: p2.id, stato: "letto" });
  r = await admin({ archiviaLetti: true });
  assert.equal(r.j.archiviati, 3);
  assert.equal(r.j.nuovi, 1);

  // ripristino da archivio
  r = await admin({ id: p4.id, stato: "letto" });
  assert.equal(r.j.archiviati, 2);

  // elimina un parere: sparisce anche la foto
  r = await admin({ id: p5.id, elimina: true });
  assert.equal(r.j.totale, 3);
  assert.equal(await a.U.ctx.storage.get("par:" + p5.id), undefined);
  assert.equal(await a.U.ctx.storage.get("parf:" + p5.id), undefined);
  assert.equal((await admin({ foto: p5.id })).j.foto, null);

  // «Elimina archiviati»
  r = await admin({ eliminaArchiviati: true });
  assert.equal(r.j.archiviati, 0);
  assert.equal(r.j.totale, 2);
});

test("pareri: dopo 24 mesi si cancellano (privacy), senza chiave admin niente", async () => {
  const a = crea();
  await a.chiama("/api/acc/parere", { corpo: { stelle: 3, dispositivo: "x" }, intestazioni: { "cf-connecting-ip": "1.1.1.1" } });
  assert.equal((await a.chiama("/api/acc/admin-pareri", { corpo: { eliminaArchiviati: true } })).status, 403);
  a.orologio.ora += 731 * 86400000;
  const r = await a.chiama("/api/acc/admin-pareri", { corpo: {}, intestazioni: ADM });
  assert.equal(r.j.totale, 0);
});
