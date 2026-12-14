// Importa file JSON nel pannello admin (14/12/2026): enigmi e casi finiscono «da approvare», con resoconto.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

const enigma = (parola, extra = {}) => ({ parola, indizi: ["uno", "due", "tre", "quattro", "cinque"], ...extra });

test("import enigmi: salvati da approvare, doppioni e non validi spiegati, stato del file ignorato", async () => {
  const a = crea(), admin = await a.giocatore("capo", { admin: true });
  const r = await a.chiama("/api/gestione/importa-json", { token: admin.token, corpo: { tipo: "enigmi", dati: { enigmi: [
    enigma("zebra", { stato: "ok" }), enigma("zebra"), { parola: "rotto", indizi: ["solo uno"] }, enigma("lampada")] } } });
  assert.equal(r.status, 200, JSON.stringify(r.j));
  assert.equal(r.j.ricevuti, 4); assert.equal(r.j.salvati, 2);
  assert.deepEqual(r.j.scartati.map((x) => x.nome).sort(), ["rotto", "zebra"]);
  assert.ok(r.j.scartati.every((x) => x.motivo));
  const elenco = (await a.chiama("/api/gestione/enigmi?filtro=nuovi", { token: admin.token })).j.enigmi.map((x) => x.parola);
  assert.ok(elenco.includes("zebra") && elenco.includes("lampada"));
});

test("import casi: caso non valido scartato col motivo", async () => {
  const a = crea(), admin = await a.giocatore("capo", { admin: true });
  const r = await a.chiama("/api/gestione/importa-json", { token: admin.token, corpo: { tipo: "casi", dati: [{ titolo: "Vuoto" }] } });
  assert.equal(r.status, 200); assert.equal(r.j.salvati, 0);
  assert.equal(r.j.scartati[0].nome, "Vuoto"); assert.match(r.j.scartati[0].motivo, /non valido/);
});

test("import: solo admin, file vuoto rifiutato", async () => {
  const a = crea(), admin = await a.giocatore("capo", { admin: true }), g = await a.giocatore("normale");
  assert.equal((await a.chiama("/api/gestione/importa-json", { token: g.token, corpo: { tipo: "enigmi", dati: [enigma("x")] } })).status, 403);
  assert.equal((await a.chiama("/api/gestione/importa-json", { token: admin.token, corpo: { tipo: "enigmi", dati: [] } })).status, 400);
});
