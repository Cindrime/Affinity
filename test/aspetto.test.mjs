// «Modifica aspetto» dal pannello admin (6/12/2026).
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea, storage } from "./ambiente.mjs";
import { Aspetto, attive } from "../eco/aspetto.js";

const JPEG = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 4, 5, 6, 7, 8]).toString("base64");
const PNG = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 9, 9]).toString("base64");

function ambiente({ podPronto = false } = {}) {
  const pod = [], ai = [];
  const D = new Aspetto({ storage: storage() }, {});
  const a = crea({
    ASPETTO: { idFromName: () => 1, get: () => ({ fetch: (r) => D.fetch(r) }) },
    AI: { run: async (m, { messages }) => {
      const p = messages[0].content; ai.push(m);
      if (p.includes("FLUX")) return { response: '{"prompt":"a golden comet over a violet nebula"}' };
      return { response: 'Ecco: {"proposte":["Sfide e leghe","Tornei stellari","Sfide e leghe","una proposta decisamente troppo lunga per stare nel pulsante della home del gioco"]}' };
    } },
    AEHTRA_CHATPOD: { attuale: async () => ({ id: "dziri4eaet9her", token: "tok" }) },
    FETCH_POD: async (url, opz) => {
      const corpo = JSON.parse(opz.body);
      pod.push({ url, corpo, token: opz.headers["x-surrexi2-token"] });
      if (corpo.lavoro || podPronto) return Response.json({ immagine: JPEG, seme: 7, ms: 11000 });
      return Response.json({ lavoro: "abcdef123456", davanti: 1 }, { status: 202 });
    },
  });
  return { ...a, pod, ai, D };
}

const leggi = async (r) => ({ status: r.status, j: await r.json().catch(() => null), h: r.headers });

test("aspetto: chi non è admin non può generare né approvare", async () => {
  const a = ambiente();
  const g = await a.giocatore("giocatore1");
  for (const rotta of ["aspetto-approva", "aspetto-genera-immagine", "aspetto-genera-scritta", "aspetto-ripristina"]) {
    const r = await a.chiama("/api/gestione/" + rotta, { token: g.token, corpo: { tipo: "scritta", chiave: "home.competizioni", testo: "Ciao", prompt: "prova" } });
    assert.equal(r.status, 403, rotta);
  }
  assert.equal((await a.chiama("/api/gestione/aspetto")).status, 403);
});

test("aspetto: immagine con FLUX, coda del pod, approvazione e ripristino", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  const g = await a.chiama("/api/gestione/aspetto-genera-immagine", { token: ad.token, corpo: { prompt: "una cometa dorata", larghezza: 900, altezza: 1575 } });
  assert.equal(g.status, 202);
  assert.equal(g.j.lavoro, "abcdef123456");
  assert.match(a.pod[0].url, /^https:\/\/dziri4eaet9her-8000\.proxy\.runpod\.net\/v1\/surrexi2\/immagini$/);
  assert.equal(a.pod[0].token, "tok");
  assert.equal(a.pod[0].corpo.riscrivi, false, "non deve passare da Mira");
  assert.match(a.pod[0].corpo.prompt, /^a golden comet over a violet nebula .*no text/);
  assert.equal(a.pod[0].corpo.larghezza, 896);
  assert.equal(a.pod[0].corpo.altezza, 1536);
  const pronta = await a.chiama("/api/gestione/aspetto-genera-immagine", { token: ad.token, corpo: { lavoro: "abcdef123456" } });
  assert.equal(pronta.status, 200);
  assert.equal(pronta.j.immagine, JPEG);

  // prima dell'approvazione i giocatori non vedono niente
  assert.deepEqual((await a.chiama("/api/aspetto")).j.immagini, {});
  const ok = await a.chiama("/api/gestione/aspetto-approva", { token: ad.token, corpo: { tipo: "immagine", chiave: "assets/grafica/sfondi/sfondo_nebulosa.jpg", immagine: pronta.j.immagine, prompt: "una cometa dorata" } });
  assert.equal(ok.status, 200, JSON.stringify(ok.j));
  const m = (await a.chiama("/api/aspetto")).j;
  const voce = m.immagini["assets/grafica/sfondi/sfondo_nebulosa.jpg"];
  assert.equal(voce.tipo, "image/jpeg");
  assert.equal(voce.chi, "capo");
  assert.equal(m.versione, 1);
  const { default: worker } = await import("../eco/worker_avventure.js");
  // l'immagine si scarica senza account
  const env = { ASPETTO: { idFromName: () => 1, get: () => ({ fetch: (r) => a.D.fetch(r) }) } };
  const img = await worker.fetch(new Request("https://affinity.test/api/aspetto/img/" + voce.v), env, { waitUntil() {} });
  assert.equal(img.status, 200);
  assert.equal(img.headers.get("content-type"), "image/jpeg");
  assert.match(img.headers.get("cache-control"), /immutable/);
  assert.equal(Buffer.from(await img.arrayBuffer()).toString("base64"), JPEG);

  // ripristino: torna l'originale e il file viene tolto
  const rip = await a.chiama("/api/gestione/aspetto-ripristina", { token: ad.token, corpo: { tipo: "immagine", chiave: "assets/grafica/sfondi/sfondo_nebulosa.jpg" } });
  assert.equal(rip.status, 200);
  assert.deepEqual((await a.chiama("/api/aspetto")).j.immagini, {});
  assert.equal((await worker.fetch(new Request("https://affinity.test/api/aspetto/img/" + voce.v), env, {})).status, 404);
  const reg = (await a.chiama("/api/gestione/aspetto", { token: ad.token })).j.registro;
  assert.equal(reg.length, 2);
  assert.match(reg[0].azione, /ripristinato/);
});

test("aspetto: rifiuta immagini non valide e percorsi strani", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  const prova = (chiave, immagine) => a.chiama("/api/gestione/aspetto-approva", { token: ad.token, corpo: { tipo: "immagine", chiave, immagine } });
  assert.equal((await prova("assets/grafica/arte/neurale.webp", Buffer.from("<svg>").toString("base64"))).status, 400);
  assert.equal((await prova("../segreti.png", PNG)).status, 400);
  assert.equal((await prova("assets/../worker.png", PNG)).status, 400);
  assert.equal((await prova("assets/grafica/skin/orbe_aurora.webp", PNG)).status, 200);
  assert.equal((await a.chiama("/api/aspetto")).j.immagini["assets/grafica/skin/orbe_aurora.webp"].tipo, "image/png");
});

test("aspetto: scritte con Workers AI, proposte pulite e approvazione", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  const g = await a.chiama("/api/gestione/aspetto-genera-scritta", { token: ad.token, corpo: { originale: "Tornei e leghe", prompt: "più avventurosa", dove: "Home, sotto Competizioni", max: 24 } });
  assert.equal(g.status, 200);
  assert.deepEqual(g.j.proposte, ["Sfide e leghe", "Tornei stellari"], "niente doppioni né testi troppo lunghi");
  assert.equal(a.pod.length, 0, "le scritte non usano il pod");
  const ok = await a.chiama("/api/gestione/aspetto-approva", { token: ad.token, corpo: { tipo: "scritta", chiave: "home.competizioni.sotto", testo: "Sfide e leghe" } });
  assert.equal(ok.status, 200);
  assert.equal((await a.chiama("/api/aspetto")).j.scritte["home.competizioni.sotto"].testo, "Sfide e leghe");
  assert.equal((await a.chiama("/api/gestione/aspetto-approva", { token: ad.token, corpo: { tipo: "scritta", chiave: "Home Sotto!", testo: "x" } })).status, 400);
});

test("aspetto: pod spento = messaggio chiaro", async () => {
  const a = ambiente();
  a.pod.length = 0;
  const ad = await a.giocatore("capo", { admin: true });
  const { rotteAspetto } = await import("../eco/aspetto.js");
  const env = {
    ASPETTO: { idFromName: () => 1, get: () => ({ fetch: (r) => a.D.fetch(r) }) },
    UTENTI: { idFromName: () => 1, get: () => ({ fetch: async () => Response.json({ profilo: { nick: "capo", admin: true } }) }) },
    AEHTRA_CHATPOD: { attuale: async () => null },
  };
  const r = await leggi(await rotteAspetto(new Request("https://x/api/gestione/aspetto-genera-immagine", { method: "POST", body: JSON.stringify({ prompt: "una cometa" }) }), env, {}));
  assert.equal(r.status, 503);
  assert.match(r.j.errore, /pod/);
  assert.ok(ad);
});

test("attive: rispetta le date dal/al (per i temi delle feste)", () => {
  const m = { versione: 3, immagini: { a: { v: "1" }, b: { v: "2", dal: "2026-12-08T00:00:00Z" }, c: { v: "3", al: "2026-12-01T00:00:00Z" } }, scritte: {} };
  assert.deepEqual(Object.keys(attive(m, Date.parse("2026-12-06T12:00:00Z")).immagini), ["a"]);
  assert.deepEqual(Object.keys(attive(m, Date.parse("2026-12-09T00:00:00Z")).immagini), ["a", "b"]);
});

test("aspetto: stile della scritta (le parole restano), proposte dall'IA o pronte, e pubblicazione", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  // l'IA del test non sa fare stili: arrivano i 3 pronti per il Natale
  const g = await a.chiama("/api/gestione/aspetto-genera-stile", { token: ad.token, corpo: { testo: "CLASSICA", prompt: "tema natalizio", dove: "Home" } });
  assert.equal(g.status, 200, JSON.stringify(g.j));
  assert.equal(g.j.stili.length, 3);
  assert.equal(g.j.stili[0].effetto, "neve");
  assert.ok(g.j.stili.every((s) => s.colori.every((c) => /^#[0-9A-F]{6}$/.test(c))));
  const ok = await a.chiama("/api/gestione/aspetto-approva", { token: ad.token, corpo: { tipo: "scritta", chiave: "home.orbe.classica", testo: "CLASSICA", stile: g.j.stili[1] } });
  assert.equal(ok.status, 200, JSON.stringify(ok.j));
  const m = (await a.chiama("/api/aspetto")).j;
  assert.equal(m.scritte["home.orbe.classica"].testo, "CLASSICA");
  assert.equal(m.scritte["home.orbe.classica"].stile.nome, "Rosso Natale");
  const no = await a.chiama("/api/gestione/aspetto-approva", { token: ad.token, corpo: { tipo: "scritta", chiave: "home.orbe.classica", testo: "CLASSICA", stile: { colori: ["rosso"] } } });
  assert.equal(no.status, 400);
});

test("aspetto: stili proposti dall'IA, ripuliti", async () => {
  const { proposteStile } = await import("../eco/stile_scritte.js");
  const stili = await proposteStile(async () => 'ok {"stili":[{"nome":"Brina","colori":["#ffffff","#aaddff"],"bagliore":"#ccefff","carattere":"sans","effetto":"neve"},{"nome":"Sbagliato","colori":["blu"]}]}',
    { testo: "CLASSICA", richiesta: "tema natalizio" });
  assert.equal(stili.length, 3);
  assert.deepEqual(stili[0], { nome: "Brina", colori: ["#FFFFFF", "#AADDFF"], carattere: "sans", effetto: "neve", bagliore: "#CCEFFF" });
  assert.equal(stili[1].nome, "Neve d'argento");
});

test("aspetto: regole e frasi dal server arrivano al gioco e si tolgono", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  const ok = (corpo) => a.chiama("/api/gestione/aspetto-regola", { token: ad.token, corpo });
  assert.equal((await ok({ tipo: "regola", chiave: "tornei.secondiEnigma", valore: 90 })).status, 200);
  assert.equal((await ok({ tipo: "regola", chiave: "funzioni.lampo", valore: false })).status, 200);
  assert.equal((await ok({ tipo: "testo", chiave: "en|Ciao", valore: "Hello" })).status, 200);
  assert.equal((await ok({ tipo: "regola", chiave: "x y", valore: 1 })).status, 400);
  assert.equal((await ok({ tipo: "testo", chiave: "xx|Ciao", valore: "Hello" })).status, 400);
  const pub = await a.chiama("/api/aspetto");
  assert.equal(pub.j.regole["tornei.secondiEnigma"].valore, 90);
  assert.equal(pub.j.regole["funzioni.lampo"].valore, false);
  assert.equal(pub.j.testi["en|Ciao"].valore, "Hello");
  await a.chiama("/api/gestione/aspetto-ripristina", { token: ad.token, corpo: { tipo: "regola", chiave: "funzioni.lampo" } });
  assert.equal((await a.chiama("/api/aspetto")).j.regole["funzioni.lampo"], undefined);
});
