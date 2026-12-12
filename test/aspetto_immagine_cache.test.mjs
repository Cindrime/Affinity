import assert from "node:assert/strict";
import { test } from "node:test";
import worker from "../eco/worker_avventure.js";
import { Aspetto } from "../eco/aspetto.js";
import { storage } from "./ambiente.mjs";

test("Un 404 per un’immagine assente non impedisce il download successivo", async (t) => {
  const archivio = storage();
  const aspetto = new Aspetto({ storage: archivio }, {});
  let lettureArchivio = 0;
  const env = {
    ASPETTO: {
      idFromName: () => 1,
      get: () => ({
        fetch(req) {
          lettureArchivio++;
          return aspetto.fetch(req);
        },
      }),
    },
  };
  const cache = new Map();
  const originale = Object.getOwnPropertyDescriptor(globalThis, "caches");
  Object.defineProperty(globalThis, "caches", {
    configurable: true,
    value: {
      default: {
        async match(req) { return cache.get(req.url)?.clone(); },
        async put(req, risposta) { cache.set(req.url, risposta.clone()); },
      },
    },
  });
  t.after(() => {
    if (originale) Object.defineProperty(globalThis, "caches", originale);
    else delete globalThis.caches;
  });

  const leggi = async (id, lingua) => {
    const lavori = [];
    const richiesta = new Request(`https://affinity.test/api/aspetto/img/${id}`, {
      headers: { "accept-language": lingua },
    });
    const risposta = await worker.fetch(richiesta, env, { waitUntil: lavoro => lavori.push(lavoro) });
    await Promise.all(lavori);
    return risposta;
  };

  const id = "a".repeat(24);
  for (const nonValido of ["", "a".repeat(25)]) {
    assert.equal((await leggi(nonValido, "en")).status, 404);
  }
  assert.equal(lettureArchivio, 0);

  const assente = await leggi(id, "en");
  assert.equal(assente.status, 404);
  assert.equal(assente.headers.get("cache-control"), "no-store");
  assert.equal(cache.size, 0);

  const dati = Buffer.from("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j3ioAAAAASUVORK5CYII=", "base64");
  await archivio.put(`img:${id}`, { dati, tipo: "image/png" });

  for (const lingua of ["en", "pt-BR"]) {
    const immagine = await leggi(id, lingua);
    assert.equal(immagine.status, 200);
    assert.equal(immagine.headers.get("content-type"), "image/png");
    assert.match(immagine.headers.get("cache-control"), /\bimmutable\b/);
    assert.deepEqual(Buffer.from(await immagine.arrayBuffer()), dati);
  }
  assert.equal(cache.size, 1);
  assert.equal(lettureArchivio, 2);
});
