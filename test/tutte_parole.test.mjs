import test from "node:test";
import assert from "node:assert/strict";
import { gzipSync } from "node:zlib";
import { cercaParola, parolaHttp, parteDi } from "../eco/tutte_parole.js";
import { compostoNoto, percentualeTesto, PEZZO_SOLUZIONE } from "../eco/composti.js";
import { INTERRUTTORI } from "../eco/interruttori.js";

// Tutte le parole (eco/tutte_parole.js, data/parole/<lingua>)
const righe = ["gattaro\tgatto", "abracadabrante\t", "perchepiu\tmotivo\tperchépiù", "torreantica\ttorre\ttorre antica", "bicchere\tbicchiere\t\t~"];
const parti = {};
for (const r of righe) (parti[await parteDi(r.split("\t")[0], 4)] ??= []).push(r);
const file = { "/data/parole/it/testa.json": JSON.stringify({ formato: 1, parti: 4 }) };
for (let i = 0; i < 4; i++) file[`/data/parole/it/p${i}.txt.gz`] = gzipSync("\n" + (parti[i] ?? []).join("\n") + "\n");
const amb = (spento) => ({
  ASSETS: { fetch: async (r) => { const f = file[new URL(r.url).pathname]; return new Response(f ?? null, { status: f ? 200 : 404 }); } },
  ASPETTO: { idFromName: () => "a", get: () => ({ fetch: async () => Response.json({ regole: spento ? { "funzioni.tutte_le_parole": { valore: false } } : {} }) }) } });
const env = amb(false);

test("parole: si trovano in ogni grafia, con la parola simile", async () => {
  assert.deepEqual(await cercaParola(env, "it", "Gattaro"), { voce: "gattaro", somiglia: "gatto", sospetta: false });
  assert.equal((await cercaParola(env, "it", "perchepiu")).voce, "perchépiù");
  assert.equal((await cercaParola(env, "it", "torreantica")).voce, "torre antica");
  assert.equal((await cercaParola(env, "it", "bicchere")).sospetta, true);
  assert.equal(await cercaParola(env, "it", "gat taro"), null);
  assert.equal(await cercaParola(env, "it", "gattar"), null);
  assert.equal(await cercaParola(env, "en", "gattaro"), null); // lingua senza dati: niente errori
  assert.equal(await cercaParola(amb(true), "it", "gattaro"), null);
  assert.ok(INTERRUTTORI.some((x) => x.chiave === "funzioni.tutte_le_parole" && x.predefinito === true));
});

test("parole: il voto è quello della parola simile, mai 100", async () => {
  const valuta = async (p) => ({ gatto: 61, torre: 20 })[p] ?? null;
  const pct = (t, esatta, e = env) => percentualeTesto(e, "it", null, t, valuta, esatta);
  assert.equal(await pct("gattaro"), 61);
  assert.equal(await pct("il gattaro"), 61);
  assert.equal(await pct("torre antica"), 20);
  assert.equal(await pct("abracadabrante"), 0);
  assert.equal(await pct("gattaro", (p) => p === "gatto"), PEZZO_SOLUZIONE);
  assert.equal(await pct("xqzwk"), null);
  assert.equal(await pct("gattaro", undefined, amb(true)), null);
  assert.equal(await compostoNoto(env, "it", "torre antica"), true);
});

test("parole: risposta per l'app", async () => {
  const chiedi = async (p, method = "GET") => parolaHttp(new Request("https://x" + p, { method }), env, p);
  assert.deepEqual(await (await chiedi("/api/parola/it/perch%C3%A9pi%C3%B9")).json(), { nota: true, voce: "perchépiù", somiglia: "motivo", sospetta: false });
  assert.deepEqual(await (await chiedi("/api/parola/it/zzzz")).json(), { nota: false });
  assert.equal((await chiedi("/api/parola/xx/gatto")).status, 404);
  assert.equal((await chiedi("/api/parola/it/%E0%A4%A")).status, 404);
  assert.equal((await chiedi("/api/parola/it/gatto", "POST")).status, 405);
});
