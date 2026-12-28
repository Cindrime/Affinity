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

test("import enigmi: stessa parola con indizi diversi entra, copie e quasi copie no", async () => {
  const a = crea(), admin = await a.giocatore("capo", { admin: true });
  const uno = ["Lavora quando tutti dormono", "Sta da solo sugli scogli", "Una lente gira senza sosta", "Non è un lampione", "Avvisa i marinai degli scogli"];
  const due = ["Un fascio taglia la nebbia", "Il guardiano saliva molte scale", "Le navi lo cercano di notte", "Ha una torre bianca e rossa", "Si accende vicino al porto"];
  const importa = async (dati) => (await a.chiama("/api/gestione/importa-json", { token: admin.token, corpo: { tipo: "enigmi", dati } })).j;
  // «faro» è già nel catalogo dell'app, con altri indizi
  const r = await importa([{ parola: "faro", indizi: uno }, { parola: "faro", indizi: due }, { parola: "faro", indizi: uno.map((t) => t + ".") }]);
  assert.equal(r.salvati, 2); assert.equal(r.scartati.length, 1); assert.match(r.scartati[0].motivo, /doppione/);
  const quasi = await importa([{ parola: "faro", indizi: [...due.slice(0, 3), "Un altro indizio nuovo", "Ancora uno diverso"] }]);
  assert.equal(quasi.salvati, 0);
  const inCoda = (await a.chiama("/api/gestione/enigmi?filtro=nuovi", { token: admin.token })).j.enigmi.filter((x) => x.parola === "faro");
  assert.equal(inCoda.length, 2); assert.ok(inCoda.every((x) => x.stato !== "ok"));
  // la produzione continua resta a un enigma per parola
  const pod = await (await a.R.fetch(new Request("https://x/api/enigmi-add", { method: "POST", body: JSON.stringify([{ parola: "faro", indizi: ["a", "b", "c", "d", "e"] }]) }))).json();
  assert.equal(pod.salvati, 0);
});

for (const file of ["2026-12-28_trenta.json", "2026-12-28_cartella.json", ...[1, 2, 3, 4, 5, 6, 7, 8].map((n) => `2026-12-29_gruppo_${n}.json`)]) test("entra tutto in «Da approvare»: " + file, async () => {
  const { readFileSync } = await import("node:fs"), { valuta } = await import("../eco/semaforo.js");
  const dati = JSON.parse(readFileSync(new URL("../strumenti/mira_import/enigmi/" + file, import.meta.url)));
  assert.ok(dati.every((e) => valuta(e).colore !== "rosso"));
  const a = crea(), admin = await a.giocatore("capo", { admin: true });
  const r = (await a.chiama("/api/gestione/importa-json", { token: admin.token, corpo: { tipo: "enigmi", dati } })).j;
  assert.deepEqual([r.salvati, r.scartati], [dati.length, []]);
});
