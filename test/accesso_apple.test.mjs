// Prove di «Accedi con Apple»: verifica del token (firma, app, scadenza) con chiavi finte.
import { test } from "node:test";
import assert from "node:assert/strict";
import { verificaTokenApple, _azzeraCache } from "../eco/accesso_apple.js";

const b64u = (x) => Buffer.from(typeof x === "string" ? x : JSON.stringify(x)).toString("base64url");
const coppia = await crypto.subtle.generateKey({ name: "RSASSA-PKCS1-v1_5", modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: "SHA-256" }, true, ["sign", "verify"]);
const pub = await crypto.subtle.exportKey("jwk", coppia.publicKey);
const chiama = async () => ({ ok: true, json: async () => ({ keys: [{ ...pub, kid: "k1", alg: "RS256", use: "sig" }] }) });
const ora = Date.parse("2026-12-14T10:00:00Z");

async function token(corpo, kid = "k1") {
  const t = b64u({ alg: "RS256", kid }) + "." + b64u(corpo);
  const firma = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", coppia.privateKey, new TextEncoder().encode(t));
  return t + "." + Buffer.from(firma).toString("base64url");
}
const base = { iss: "https://appleid.apple.com", aud: "com.affinityla.affinity", sub: "001.abc", exp: ora / 1000 + 600, email: "X@privaterelay.appleid.com", email_verified: "true" };

test("token valido", async () => {
  _azzeraCache();
  const r = await verificaTokenApple(await token(base), { chiama, ora });
  assert.deepEqual(r, { sub: "001.abc", email: "x@privaterelay.appleid.com", emailVerificata: true });
});
test("altra app, scaduto, emittente sbagliato, firma alterata", async () => {
  _azzeraCache();
  assert.ok((await verificaTokenApple(await token({ ...base, aud: "com.altro" }), { chiama, ora })).errore);
  assert.ok((await verificaTokenApple(await token({ ...base, exp: ora / 1000 - 1 }), { chiama, ora })).errore);
  assert.ok((await verificaTokenApple(await token({ ...base, iss: "https://falso.example" }), { chiama, ora })).errore);
  const t = await token(base);
  const alterato = t.split(".")[0] + "." + b64u({ ...base, sub: "altro" }) + "." + t.split(".")[2];
  assert.ok((await verificaTokenApple(alterato, { chiama, ora })).errore);
  assert.ok((await verificaTokenApple(await token(base, "sconosciuta"), { chiama, ora })).errore);
  assert.ok((await verificaTokenApple("non-un-token", { chiama, ora })).errore);
});

test("rotta /api/acc/apple: crea, ritrova senza email, collega email esistente, elimina", async () => {
  const { crea } = await import("./ambiente.mjs");
  const a = crea({ APPLE_CHIAVI_FETCH: chiama });
  const adesso = Date.now();
  const t = (c) => token({ ...base, exp: adesso / 1000 + 600, ...c });
  const r1 = await a.chiama("/api/acc/apple", { corpo: { credential: await t({}), nome: "Ada Rossi" } });
  assert.equal(r1.status, 200, JSON.stringify(r1.j));
  assert.equal(r1.j.nuovo, true);
  assert.equal(r1.j.profilo.provider, "apple");
  assert.equal(r1.j.profilo.nome, "Ada Rossi");
  // seconda volta Apple non manda l'email: stesso account
  const r2 = await a.chiama("/api/acc/apple", { corpo: { credential: await t({ email: undefined, email_verified: undefined }) } });
  assert.equal(r2.status, 200);
  assert.equal(r2.j.nuovo, false);
  assert.equal(r2.j.profilo.id, r1.j.profilo.id);
  // email vera già registrata con password: Apple si collega a quell'account
  const g = await a.giocatore("bianca");
  const r3 = await a.chiama("/api/acc/apple", { corpo: { credential: await t({ sub: "002.xyz", email: "bianca@prova.it" }) } });
  assert.equal(r3.j.profilo.id, g.id);
  // eliminare l'account toglie anche il legame con Apple: al prossimo accesso è un account nuovo
  const del = await a.chiama("/api/acc/elimina-account", { token: r1.j.token, corpo: { conferma: "ELIMINA" } });
  assert.equal(del.status, 200);
  const r4 = await a.chiama("/api/acc/apple", { corpo: { credential: await t({ email: undefined }) } });
  assert.equal(r4.j.nuovo, true);
  assert.notEqual(r4.j.profilo.id, r1.j.profilo.id);
  // token di un'altra app rifiutato
  const r5 = await a.chiama("/api/acc/apple", { corpo: { credential: await t({ aud: "com.altro" }) } });
  assert.equal(r5.status, 401);
});
