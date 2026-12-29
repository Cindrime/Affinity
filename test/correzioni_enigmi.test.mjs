// Correzioni di enigmi già importati (eco/correzioni_enigmi.js): solo dove il testo è ancora quello, una volta per file.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { crea } from "./ambiente.mjs";
import { importaMira } from "../worker.js";
import { correggi } from "../eco/correzioni_enigmi.js";
import { valuta } from "../eco/semaforo.js";

const D = new URL("../strumenti/mira_import/", import.meta.url), leggi = (f) => JSON.parse(readFileSync(new URL(f, D)));

test("correzioni: entrano una volta, stato e modifiche dell'admin restano", async () => {
  const a = crea(), admin = await a.giocatore("capo", { admin: true });
  const it = { accettate: ["fagioli"], indizi: ["uno sbalio", "due", "tre", "quattro", "cinque"], spiegazioni: ["a", "b", "c", "d", "e"] };
  const file = { "/strumenti/mira_import/indice.json": { enigmi: ["base.json"] },
    "/strumenti/mira_import/enigmi/base.json": [{ parola: "fagioli", forme: ["fagioli"], indizi: it.indizi, spiegazioni: it.spiegazioni, categoria: "mare", temi: ["mare"], lingue: { it, en: { ...it, accettate: ["beans"] } } }] };
  const env = { ...a.env, ASSETS: { fetch: async (r) => { const p = new URL(r.url).pathname; return p in file ? Response.json(file[p]) : new Response("no", { status: 404 }); } } };
  await importaMira(env);
  const tutti = async () => (await a.chiama("/api/gestione/enigmi?filtro=nuovi", { token: admin.token })).j.enigmi;
  const { id } = (await tutti()).find((x) => x.parola === "fagioli");
  const c = { id, parola: "fagioli", accettate: { it: { prima: ["fagioli"], dopo: ["fagioli", "fagiolo"] }, en: { prima: ["beans"], dopo: ["beans", "bean"] } },
    testi: [{ lingua: "it", campo: "indizi", indice: 0, prima: "uno sbalio", dopo: "uno sbaglio" }, { lingua: "it", campo: "indizi", indice: 1, prima: "altro", dopo: "mai" }], categoria: { prima: "mare", dopo: "cucina" } };
  file["/strumenti/mira_import/indice.json"].correzioni = ["c.json"];
  file["/strumenti/mira_import/correzioni/c.json"] = [c, { ...c, parola: "ceci" }, { ...c, id: "aehtra-999" }];
  const [esito] = await importaMira(env);
  assert.deepEqual([esito.corretti, esito.saltati], [1, 2]);
  assert.equal((await importaMira(env)).length, 0);
  const pub = (await a.chiama("/api/enigmi?da=0&correzioni=1")).j;
  assert.equal(pub.correzioni["c.json"].corretti, 1);
  assert.ok(pub.scartati.includes(id), "resta da approvare");
  await a.chiama("/api/gestione/enigma", { token: admin.token, corpo: { id, stato: "ok" } });
  const e = (await a.chiama("/api/enigmi?approvati=1")).j.enigmi.find((x) => x.id === id);
  assert.deepEqual(e.forme, ["fagioli", "fagiolo"]); assert.deepEqual(e.lingue.en.accettate, ["beans", "bean"]);
  assert.equal(e.indizi[0], "uno sbaglio"); assert.equal(e.indizi[1], "due"); assert.equal(e.lingue.it.indizi[0], "uno sbaglio");
  assert.equal(e.categoria, "cucina");
  assert.deepEqual(correggi({ ...e, forme: ["fagioli", "borlotti"] }, c).enigma.forme, ["fagioli", "borlotti", "fagiolo"]);
  assert.equal(correggi(e, c).cambi, 0);
  assert.equal((await a.chiama("/api/enigmi-correggi", { corpo: [c] })).j?.corretti, undefined, "da fuori non si raggiunge");
});

test("i file delle correzioni combaciano con gli enigmi importati e non crea bocciati", () => {
  let n = 993; const M = {};
  for (let g = 1; g <= 8; g++) for (const e of leggi(`enigmi/2026-12-29_gruppo_${g}.json`)) M["aehtra-" + ++n] = e;
  assert.equal(n, 2545);
  for (const f of leggi("indice.json").correzioni) for (const c of leggi("correzioni/" + f)) {
    const r = correggi(M[c.id], c);
    assert.ok(r.cambi, f + " " + c.id + " " + (r.motivo || "nessun cambio"));
    for (const t of c.testi || []) assert.equal(r.enigma.lingue[t.lingua][t.campo][t.indice], t.dopo, f + " " + c.id);
    M[c.id] = r.enigma;
    assert.notEqual(valuta(r.enigma).colore, "rosso", c.id);
  }
});
