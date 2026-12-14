// Enigmi di Mira importati da soli dal server (strumenti/mira_import, 14/12/2026): una volta per file, in «Da approvare».
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { importaMira } from "../worker.js";

const enigma = (parola) => ({ parola, origine: "mira-v2", indizi: ["uno", "due", "tre", "quattro", "cinque"] });

test("import automatico di Mira: salva una volta sola e finisce tra i nuovi", async () => {
  const a = crea(), admin = await a.giocatore("capo", { admin: true });
  const file = { "/strumenti/mira_import/indice.json": { enigmi: ["prova.json", "../fuori.json"] },
    "/strumenti/mira_import/enigmi/prova.json": [enigma("zebra"), enigma("lampada")] };
  const env = { ...a.env, ASSETS: { fetch: async (r) => { const p = new URL(r.url).pathname; return p in file ? Response.json(file[p]) : new Response("no", { status: 404 }); } } };
  const primo = await importaMira(env);
  assert.equal(primo.length, 1); assert.equal(primo[0].salvati, 2);
  assert.equal((await importaMira(env)).length, 0);
  const elenco = (await a.chiama("/api/gestione/enigmi?filtro=nuovi", { token: admin.token })).j.enigmi.map((x) => x.parola);
  assert.ok(elenco.includes("zebra") && elenco.includes("lampada"));
});

test("traduzioni di Mira: le lingue entrano nell'enigma approvato, una volta per file", async () => {
  const a = crea(), admin = await a.giocatore("capo", { admin: true });
  const v = (p) => ({ accettate: [p], indizi: ["uno " + p, "due", "tre", "quattro", "cinque"] });
  const file = { "/strumenti/mira_import/indice.json": { enigmi: ["base.json"], traduzioni: ["t1.json"] },
    "/strumenti/mira_import/enigmi/base.json": [enigma("giraffa")] };
  const env = { ...a.env, ASSETS: { fetch: async (r) => { const p = new URL(r.url).pathname; return p in file ? Response.json(file[p]) : new Response("no", { status: 404 }); } } };
  await importaMira(env);
  const e = (await a.chiama("/api/gestione/enigmi?filtro=nuovi", { token: admin.token })).j.enigmi.find((x) => x.parola === "giraffa");
  assert.equal((await a.chiama("/api/gestione/enigma", { token: admin.token, corpo: { id: e.id, stato: "ok" } })).status, 200);
  file["/strumenti/mira_import/traduzioni/t1.json"] = [{ id: e.id, lingue: { en: v("giraffe"), es: v("jirafa"), pt: v("girafa"), fr: v("girafe") }, fallite: { de: "indizio 2 non regge" } }];
  const esiti = await importaMira(env);
  assert.equal(esiti.length, 1); assert.equal(esiti[0].lingue, 4); assert.equal(esiti[0].fallite, 1);
  assert.equal((await importaMira(env)).length, 0, "ogni file una volta sola");
  const appr = (await a.chiama("/api/enigmi?approvati=1")).j.enigmi.find((x) => x.id === e.id);
  assert.deepEqual(Object.keys(appr.lingue).sort(), ["en", "es", "fr", "it", "pt"]);
  assert.equal(appr.stato, "ok");
  assert.equal(appr.traduzioneFallita.de.motivo, "indizio 2 non regge");
});
