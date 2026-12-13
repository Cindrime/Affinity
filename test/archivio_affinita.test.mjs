import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { crc32 as crcNode } from "node:zlib";
import { crc32, intestazione, manifesto, parti } from "../strumenti/archivio_affinita.mjs";
import { archivioHttp } from "../eco/archivio_affinita.js";

const root = new URL("../", import.meta.url);
const archivio = new Uint8Array(await readFile(new URL("apps/gioco/assets/dati/affinita.bin", root)));
const motivi = new Uint8Array(await readFile(new URL("apps/gioco/assets/dati/motivi_affinita.gz", root)));
const m = manifesto(archivio, motivi);
// come dopo strumenti/web/prepara.mjs: le due parti, i motivi e il manifesto tra gli asset del Worker
const [a, b] = parti(archivio);
const asset = {
  "/gioco/assets/assets/dati/affinita.bin.0": a,
  "/gioco/assets/assets/dati/affinita.bin.1": b,
  "/gioco/assets/assets/dati/motivi_affinita.gz": motivi,
  "/gioco/assets/assets/dati/affinita-archivio.json": new TextEncoder().encode(JSON.stringify(m)),
};
const env = (extra = {}) => ({ ...extra, ASSETS: { fetch: async (req) => {
  const x = asset[new URL(req.url).pathname];
  return x ? new Response(x) : new Response(null, { status: 404 });
} } });
const chiedi = (e, p) => archivioHttp(new Request("https://cindrime.eu" + p), e, p);

test("Archivio affinità: CRC uguale a quello di zlib e versione nell'intestazione", () => {
  if (typeof crcNode === "function") {
    for (const x of [new Uint8Array(0), motivi, a.subarray(0, 100000)]) assert.equal(crc32(x), (crcNode(x) >>> 0).toString(16).padStart(8, "0"));
  }
  assert.equal(crc32(a, b), crc32(archivio));
  const h = intestazione(archivio);
  assert.match(h.contenuto, /^[0-9a-f]{8}-\d+$/);
  assert.equal(m.versione, h.contenuto);
  assert.equal(m.firma, h.vocabolario);
  assert.equal(m.soluzioni, Object.keys(h.righe).length);
  assert.equal(m.parti.reduce((s, p) => s + p.byte, 0), archivio.length);
  assert.ok(m.parti.every((p) => p.byte < 25 * 1024 * 1024));
});

test("Archivio affinità: manifesto, parti da riattaccare e versioni vecchie rifiutate", async () => {
  const r = await chiedi(env(), "/api/affinita/archivio");
  assert.equal(r.status, 200);
  const j = await r.json();
  assert.equal(j.versione, m.versione);
  assert.equal(j.righe, m.firma);
  assert.equal(j.allineato, m.pesi === null);
  const pezzi = [];
  for (const n of ["0", "1"]) {
    const p = await chiedi(env(), `/api/affinita/archivio/${j.versione}/${n}`);
    assert.equal(p.status, 200);
    assert.match(p.headers.get("cache-control"), /immutable/);
    const bytes = new Uint8Array(await p.arrayBuffer());
    assert.equal(bytes.length, j.parti[+n].byte);
    assert.equal(crc32(bytes), j.parti[+n].crc);
    assert.equal(p.headers.get("x-affinity-crc"), j.parti[+n].crc);
    pezzi.push(bytes);
  }
  assert.equal(crc32(...pezzi), j.crc);
  const mv = new Uint8Array(await (await chiedi(env(), `/api/affinita/archivio/${j.versione}/motivi`)).arrayBuffer());
  assert.equal(crc32(mv), j.motivi.crc);
  assert.equal((await chiedi(env(), "/api/affinita/archivio/00000000-1/0")).status, 404);
  assert.equal((await chiedi(env(), `/api/affinita/archivio/${j.versione}/2`)).status, 404);
  assert.equal((await chiedi(env(), "/api/affinita/archivio/../affinita.bin")).status, 404);
});

test("Archivio affinità: con altri pesi sul Worker il manifesto lo dice e cambia la versione delle righe", async () => {
  const j = await (await chiedi(env({ AFFINITY_PESI_4: "54.2,38.5,1,6.3" }), "/api/affinita/archivio")).json();
  assert.deepEqual(j.pesiServer, [54.2, 38.5, 1, 6.3]);
  assert.notEqual(j.righe, m.firma);
  assert.equal(j.allineato, JSON.stringify(m.pesi) === JSON.stringify([54.2, 38.5, 1, 6.3]));
});
