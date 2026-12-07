// Cervello unico dell'IA di Allusive (dicembre 2026): Mira ovunque si trovi, oppure la vecchia Surrexi.
import { test, afterEach } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { corpoPerMira } from "../eco/cervello.js";

const originale = globalThis.fetch;
afterEach(() => { globalThis.fetch = originale; });

const RISPOSTA = { choices: [{ message: { role: "assistant", content: "Ciao dal cervello" } }] };

/** pod: chi risponde. mira = {provider,id} o null; surrexi = true se la vecchia macchina è pronta. */
function ambiente({ mira = { provider: "thunder", id: "0b8f3a2c-1d2e-4f50-9a6b-7c8d9e0f1a2b" }, surrexi = false } = {}) {
  const chiamate = [];
  globalThis.fetch = async (url, opz = {}) => {
    const u = String(url);
    chiamate.push({ url: u, corpo: opz.body ? JSON.parse(opz.body) : null, h: opz.headers || {} });
    if (u.startsWith("https://api.runpod.io")) return new Response("{}", { status: 500 });
    if (u.endsWith("/salute")) return surrexi ? Response.json({ pronto: true }) : new Response("no", { status: 503 });
    if (u.endsWith("/v1/audio/speech")) return new Response(new Uint8Array([82, 73, 70, 70]), { headers: { "content-type": "audio/wav" } });
    return Response.json(RISPOSTA);
  };
  const a = crea({ AEHTRA_CHATPOD: { attuale: async () => (mira ? { ...mira, token: "tok-mira" } : null) } });
  return { ...a, chiamate };
}
const chat = (a, corpo) => a.chiama("/api/aehtra/chat", { corpo });

test("cervello: per scelta predefinita il gioco parla con Mira, ovunque si trovi (Thunder)", async () => {
  const a = ambiente();
  const r = await chat(a, { gioco: true, messages: [{ role: "user", content: "Un indizio per «stella» /no_think" }], max_tokens: 120 });
  assert.equal(r.status, 200);
  assert.equal(r.j.choices[0].message.content, "Ciao dal cervello");
  const c = a.chiamate.find((x) => x.url.includes("/v1/surrexi2/completions"));
  assert.equal(c.url, "https://0b8f3a2c-1d2e-4f50-9a6b-7c8d9e0f1a2b-8000.thundercompute.net/v1/surrexi2/completions");
  assert.equal(c.h["x-surrexi2-token"], "tok-mira");
  assert.equal(c.corpo.personalita, "surrexi2");
  assert.equal(c.corpo.max_tokens, 120);
});

test("cervello: se Mira si sposta su RunPod la segue senza toccare nulla", async () => {
  const a = ambiente({ mira: { provider: "runpod", id: "abc123pod" } });
  await chat(a, { gioco: true, messages: [{ role: "user", content: "ciao" }] });
  assert.ok(a.chiamate.some((x) => x.url === "https://abc123pod-8000.proxy.runpod.net/v1/surrexi2/completions"));
});

test("cervello: con Surrexi scelta e collegata si usa la vecchia macchina; se si spegne si torna a Mira", async () => {
  const a = ambiente({ surrexi: true });
  await a.R.ctx.storage.put("podurl", "https://vecchiasurrexi-8000.proxy.runpod.net");
  const ad = await a.giocatore("capo", { admin: true });
  const s = await a.chiama("/api/gestione/cervello", { token: ad.token, corpo: { scelta: "surrexi" } });
  assert.equal(s.status, 200);
  assert.equal(s.j.scelta, "surrexi");
  assert.equal(s.j.attivo, "surrexi");
  assert.deepEqual(s.j.mira, { accesa: true, dove: "Thunder" });
  await chat(a, { gioco: true, messages: [{ role: "user", content: "ciao" }] });
  assert.ok(a.chiamate.some((x) => x.url === "https://vecchiasurrexi-8000.proxy.runpod.net/v1/chat/completions"));

  const b = ambiente({ surrexi: false });
  await b.R.ctx.storage.put("podurl", "https://spentasurrexi-8000.proxy.runpod.net");
  const ad2 = await b.giocatore("capo", { admin: true });
  const s2 = await b.chiama("/api/gestione/cervello", { token: ad2.token, corpo: { scelta: "surrexi" } });
  assert.equal(s2.j.attivo, "mira");
  assert.equal(s2.j.surrexi.collegata, false);
  await chat(b, { gioco: true, messages: [{ role: "user", content: "ciao" }] });
  assert.ok(b.chiamate.some((x) => x.url.includes("thundercompute.net/v1/surrexi2/completions")));
});

test("cervello: tutti e due spenti → messaggio chiaro, nessun tentativo di accendere pod RunPod", async () => {
  const a = ambiente({ mira: null });
  const r = await chat(a, { gioco: true, messages: [{ role: "user", content: "ciao" }] });
  assert.equal(r.status, 503);
  assert.match(r.j.errore, /Mira è spenta/);
  assert.ok(!a.chiamate.some((x) => x.url.includes("/pods/") && x.url.includes("start")));
});

test("cervello: solo gli admin vedono e cambiano la scelta; scelte inventate rifiutate", async () => {
  const a = ambiente();
  const g = await a.giocatore("giocatore1");
  assert.equal((await a.chiama("/api/gestione/cervello", { token: g.token })).status, 403);
  const ad = await a.giocatore("capo", { admin: true });
  assert.equal((await a.chiama("/api/gestione/cervello", { token: ad.token, corpo: { scelta: "gpt" } })).status, 400);
  const s = await a.chiama("/api/gestione/cervello", { token: ad.token });
  assert.equal(s.j.scelta, "mira");
  assert.equal(s.j.attivo, "mira");
});

test("cervello: le istruzioni di sistema del gioco arrivano a Mira dentro l'ultima domanda", () => {
  const c = corpoPerMira({ stream: true, max_tokens: 900, temperature: 0.7, messages: [
    { role: "system", content: "Sei Surrexi, la guida di Allusive." },
    { role: "user", content: "prima" }, { role: "assistant", content: "risposta" },
    { role: "user", content: [{ type: "text", text: "cosa vedi?" }, { type: "image_url", image_url: { url: "data:image/jpeg;base64,AAAA" } }] },
  ] });
  assert.equal(c.personalita, "surrexi2");
  assert.equal(c.stream, true);
  assert.equal(c.max_tokens, 900);
  assert.ok(!c.messages.some((m) => m.role === "system"));
  assert.equal(c.messages[0].content, "prima");
  assert.match(c.messages[2].content[0].text, /^Istruzioni del gioco Allusive[\s\S]*Sei Surrexi[\s\S]*Richiesta:\ncosa vedi\?$/);
  assert.equal(c.messages[2].content[1].type, "image_url");
});

test("cervello: la voce segue Mira (su Thunder dal suo percorso d'ingresso, su RunPod diretta)", async () => {
  const a = ambiente({ mira: { provider: "thunder", id: "0b8f3a2c-1d2e-4f50-9a6b-7c8d9e0f1a2b", accesso: "percorso-segreto-1234" } });
  const r = await a.chiama("/api/aehtra/voce", { corpo: { testo: "Ciao" } });
  assert.equal(r.status, 200);
  assert.ok(a.chiamate.some((x) => x.url === "https://0b8f3a2c-1d2e-4f50-9a6b-7c8d9e0f1a2b-8000.thundercompute.net/percorso-segreto-1234/v1/audio/speech"));

  const b = ambiente({ mira: { provider: "runpod", id: "abc123pod" } });
  assert.equal((await b.chiama("/api/aehtra/voce", { corpo: { testo: "Ciao" } })).status, 200);
  assert.ok(b.chiamate.some((x) => x.url === "https://abc123pod-8000.proxy.runpod.net/v1/audio/speech"));

  // Thunder senza percorso (server di Mira non ancora aggiornato) e nessuna Surrexi: voce spenta, niente indirizzi a caso
  const c = ambiente({ mira: { provider: "thunder", id: "0b8f3a2c-1d2e-4f50-9a6b-7c8d9e0f1a2b" } });
  const rc = await c.chiama("/api/aehtra/voce", { corpo: { testo: "Ciao" } });
  assert.equal(rc.status, 503);
  assert.ok(!c.chiamate.some((x) => x.url.includes("audio/speech")));
});

test("cervello: la A100 su Thunder ha un id corto (5qbvdn14): va su thundercompute.net", async () => {
  const a = ambiente({ mira: { provider: "thunder", id: "5qbvdn14" } });
  const r = await chat(a, { gioco: true, messages: [{ role: "user", content: "ciao /no_think" }], max_tokens: 50 });
  assert.equal(r.status, 200);
  assert.ok(a.chiamate.some((x) => x.url === "https://5qbvdn14-8000.thundercompute.net/v1/surrexi2/completions"));
});
