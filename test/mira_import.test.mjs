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
