import assert from "node:assert/strict";
import test from "node:test";
import worker from "../eco/worker_avventure.js";
import { percorsoDati } from "../eco/affinita.js";
import { crea } from "./ambiente.mjs";

function richiedi(a, parola, opzioni) {
  const url = new URL("https://affinity.test/api/affinita/riga");
  if (parola !== undefined) url.searchParams.set("parola", parola);
  return worker.fetch(new Request(url, opzioni), a.env, { waitUntil() {} });
}

test("Affinità: richieste incomplete e metodi non ammessi vengono respinti prima di leggere gli asset", async () => {
  let letture = 0;
  const a = crea();
  a.env.ASSETS = {
    fetch: async () => {
      letture++;
      return new Response(null, { status: 404 });
    },
  };
  const metodo = await richiedi(a, "stella", { method: "POST" });
  assert.equal(metodo.status, 405);
  assert.equal(metodo.headers.get("allow"), "GET");
  assert.equal(await metodo.text(), "");
  for (const parola of [undefined, "   ", "a".repeat(65)]) {
    const richiesta = await richiedi(a, parola);
    assert.equal(richiesta.status, 400);
    assert.equal(await richiesta.text(), "");
  }
  assert.equal(letture, 0);
});

test("Affinità: un archivio indisponibile restituisce 503 con indicazione di riprovare", async () => {
  const a = crea();
  a.env.ASSETS = { fetch: async () => new Response(null, { status: 404 }) };
  const risposta = await richiedi(a, "stella");
  assert.equal(risposta.status, 503);
  assert.equal(risposta.headers.get("retry-after"), "30");
  assert.equal(await risposta.text(), "");
});

test("Affinità: ricerca pubblica ripetibile anche senza lingua riconosciuta", async () => {
  const a = crea();
  const asset = new Map([
    [percorsoDati + "vocabolario.txt", "stella\nluna"],
    [percorsoDati + "vettori.bin", new Uint8Array([1, 1])],
    ["/data/affinita/extra.json", "[]"],
    ["/data/affinita/vettori-extra.bin", new Uint8Array()],
    ["/data/affinita/versione.json", '{"firma":"test"}'],
    ["/data/affinita/0.gz", "{}"],
  ]);
  a.env.ASSETS = {
    fetch: async (req) => {
      const contenuto = asset.get(new URL(req.url).pathname);
      return contenuto === undefined ? new Response(null, { status: 404 }) : new Response(contenuto);
    },
  };
  const ignota = await richiedi(a, "sconosciuta");
  assert.equal(ignota.status, 404);
  assert.equal(await ignota.text(), "");
  const prima = await richiedi(a, "stella");
  const seconda = await richiedi(a, " Stella ", { headers: { "accept-language": "xx" } });
  for (const risposta of [prima, seconda]) {
    assert.equal(risposta.status, 200);
    assert.equal(risposta.headers.get("content-type"), "application/octet-stream");
    assert.equal(risposta.headers.get("x-affinity-vocabolario"), "test");
  }
  assert.deepEqual(await prima.arrayBuffer(), await seconda.arrayBuffer());
});
