// Catalogo Studio dal pannello admin: premi, skin dei personaggi e bundle del negozio (6/12/2026).
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea, storage } from "./ambiente.mjs";
import { Aspetto } from "../eco/aspetto.js";
import { pulisciPremio, pulisciBundle } from "../eco/catalogo.js";

const PNG = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 1, 2, 3]).toString("base64");
const MP4 = Buffer.from([0, 0, 0, 0x18, 0x66, 0x74, 0x79, 0x70, 0x69, 0x73, 0x6f, 0x6d, 9, 9]).toString("base64");
const PNG2 = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 4, 5, 6]).toString("base64");

function ambiente(pod0 = { id: "dziri4eaet9her", token: "tok" }) {
  const pod = [];
  const D = new Aspetto({ storage: storage() }, {});
  const a = crea({
    ASPETTO: { idFromName: () => 1, get: () => ({ fetch: (r) => D.fetch(r) }) },
    AI: { run: async (m, { messages }) => {
      const p = messages[0].content;
      if (p.includes("FLUX")) return { response: '{"prompt":"a crystal cup with a star"}' };
      if (p.includes("Traduci")) return { response: '{"nome":{"en":"Ice Cup","es":"Copa de hielo","pt":"Taça de gelo","fr":"Coupe de glace","de":"Eispokal"}}' };
      return { response: "" };
    } },
    AEHTRA_CHATPOD: { attuale: async () => pod0 },
    FETCH_POD: async (url, opz) => {
      pod.push({ ...JSON.parse(opz.body), url });
      if (url.endsWith("/video")) return JSON.parse(opz.body).lavoro ? Response.json({ video: MP4, seme: 2, ms: 50000 }) : Response.json({ lavoro: "abcdef123456", davanti: 0 }, { status: 202 });
      return Response.json({ immagine: PNG, seme: 1, ms: 9000 });
    },
  });
  return { ...a, pod, D };
}

async function carica(a, token, img = PNG) {
  const r = await a.chiama("/api/gestione/studio-carica-immagine", { token, corpo: { immagine: img } });
  assert.equal(r.status, 200, JSON.stringify(r.j));
  return r.j.impronta;
}

const coppa = (img) => ({ tipo: "coppa", nome: { it: "Coppa di ghiaccio" }, come: { it: "Risolvi 10 enigmi a dicembre" }, rarita: "Epica",
  regola: { misura: "vittorieEvento", soglia: 10 }, dal: "2026-12-01T00:00:00Z", al: "2027-01-01T00:00:00Z", img, prezzo: 900 });

test("catalogo: solo gli admin", async () => {
  const a = ambiente();
  const g = await a.giocatore("giocatore1");
  for (const r of ["studio-carica-immagine", "studio-salva-premio", "studio-salva-bundle", "studio-stato", "studio-elimina", "studio-traduci"]) {
    assert.equal((await a.chiama("/api/gestione/" + r, { token: g.token, corpo: {} })).status, 403, r);
  }
});

test("catalogo: premio bozza → pubblicato → ritirato, i giocatori vedono solo quelli pubblicati", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  const img = await carica(a, ad.token);
  const s = await a.chiama("/api/gestione/studio-salva-premio", { token: ad.token, corpo: { voce: coppa(img) } });
  assert.equal(s.status, 200, JSON.stringify(s.j));
  const id = s.j.id;
  assert.match(id, /^x_coppa_di_ghiaccio_[0-9a-f]{6}$/);
  assert.equal(s.j.manifesto.premi[id].stato, "bozza");
  assert.deepEqual((await a.chiama("/api/aspetto")).j.premi, {}, "la bozza non si vede");

  assert.equal((await a.chiama("/api/gestione/studio-stato", { token: ad.token, corpo: { id, stato: "pubblicato" } })).status, 200);
  let m = (await a.chiama("/api/aspetto")).j;
  assert.equal(m.premi[id].nome.it, "Coppa di ghiaccio");
  assert.equal(m.premi[id].prezzo, 900);
  assert.equal(m.premi[id].prompt, undefined, "niente dati interni ai giocatori");
  assert.equal(m.premi[id].chi, undefined);
  // l'immagine si scarica come quelle di «Modifica aspetto»
  const { default: worker } = await import("../eco/worker_avventure.js");
  const env = { ASPETTO: { idFromName: () => 1, get: () => ({ fetch: (r) => a.D.fetch(r) }) } };
  const r = await worker.fetch(new Request("https://affinity.test/api/aspetto/img/" + img), env, { waitUntil() {} });
  assert.equal(r.status, 200);
  assert.equal(r.headers.get("content-type"), "image/png");

  // pubblicato non torna bozza e non si elimina; si ritira e resta visibile a chi l'ha vinto
  assert.equal((await a.chiama("/api/gestione/studio-stato", { token: ad.token, corpo: { id, stato: "bozza" } })).status, 400);
  assert.equal((await a.chiama("/api/gestione/studio-elimina", { token: ad.token, corpo: { id } })).status, 400);
  assert.equal((await a.chiama("/api/gestione/studio-stato", { token: ad.token, corpo: { id, stato: "ritirato" } })).status, 200);
  m = (await a.chiama("/api/aspetto")).j;
  assert.equal(m.premi[id].stato, "ritirato");
});

test("catalogo: le immagini di bozze e premi non vengono cancellate dalle modifiche d'aspetto", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  const img = await carica(a, ad.token);
  await a.chiama("/api/gestione/studio-salva-premio", { token: ad.token, corpo: { voce: coppa(img) } });
  // una modifica d'aspetto fa pulizia delle immagini non usate
  await a.chiama("/api/gestione/aspetto-approva", { token: ad.token, corpo: { tipo: "immagine", chiave: "assets/grafica/skin/orbe_aurora.webp", immagine: PNG2 } });
  await a.chiama("/api/gestione/aspetto-ripristina", { token: ad.token, corpo: { tipo: "immagine", chiave: "assets/grafica/skin/orbe_aurora.webp" } });
  assert.ok(await a.D.ctx.storage.get("img:" + img), "l'immagine del premio resta");
});

test("catalogo: skin dei personaggi per un evento e bundle a monete", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  const base = await carica(a, ad.token), parla = await carica(a, ad.token, PNG2);
  const skin = { tipo: "skin", personaggio: "nyx", nome: { it: "Nyx di Natale" }, rarita: "Leggendaria", regola: { misura: "manuale" },
    pose: { base, parla }, evento: true, dal: "2026-12-20T00:00:00Z", al: "2027-01-07T00:00:00Z", prezzo: 1200 };
  const s = await a.chiama("/api/gestione/studio-salva-premio", { token: ad.token, corpo: { voce: skin } });
  assert.equal(s.status, 200, JSON.stringify(s.j));
  assert.deepEqual(s.j.manifesto.premi[s.j.id].pose, { base, parla });
  assert.equal(s.j.manifesto.premi[s.j.id].evento, true);

  const bundle = { nome: { it: "Scrigno di Natale" }, img: base, prezzo: 1500, valore: 2400,
    contenuto: [{ tipo: "oggetto", id: s.j.id }, { tipo: "gettoni", n: 5 }, { tipo: "scudi", n: 1 }], dal: "2026-12-01T00:00:00Z", al: "2099-01-01T00:00:00Z", limite: 1 };
  const b = await a.chiama("/api/gestione/studio-salva-bundle", { token: ad.token, corpo: { voce: bundle } });
  assert.equal(b.status, 200, JSON.stringify(b.j));
  assert.equal((await a.chiama("/api/gestione/studio-stato", { token: ad.token, corpo: { bundle: true, id: b.j.id, stato: "pubblicato" } })).status, 200);
  const m = (await a.chiama("/api/aspetto")).j;
  assert.equal(m.bundle[b.j.id].prezzo, 1500);
  assert.equal(m.bundle[b.j.id].limite, 1);
  // un bundle si può rimettere in bozza ed eliminare
  assert.equal((await a.chiama("/api/gestione/studio-stato", { token: ad.token, corpo: { bundle: true, id: b.j.id, stato: "bozza" } })).status, 200);
  assert.equal((await a.chiama("/api/gestione/studio-elimina", { token: ad.token, corpo: { bundle: true, id: b.j.id } })).status, 200);
  assert.deepEqual((await a.chiama("/api/aspetto")).j.bundle, {});
});

test("catalogo: regole dei premi e dei bundle", () => {
  const img = "a".repeat(24);
  assert.match(pulisciPremio({ tipo: "spada", nome: "x", img })[1], /Tipo/);
  assert.match(pulisciPremio({ tipo: "medaglia", nome: {}, img })[1], /nome/);
  assert.match(pulisciPremio({ tipo: "medaglia", nome: "Stella", regola: { misura: "risolti", soglia: 0 }, img })[1], /soglia/);
  assert.match(pulisciPremio({ tipo: "medaglia", nome: "Stella", regola: { misura: "partiteEvento", soglia: 5 }, img })[1], /date/);
  assert.match(pulisciPremio({ tipo: "medaglia", nome: "Stella", regola: { misura: "tema", soglia: 5 }, img })[1], /tema/);
  assert.match(pulisciPremio({ tipo: "skin", nome: "Nyx", personaggio: "pippo", pose: { base: img } })[1], /personaggio/);
  const [v] = pulisciPremio({ tipo: "medaglia", nome: "Stella", regola: { misura: "inventata", soglia: 5 }, img, prezzo: "" });
  assert.deepEqual(v.regola, { misura: "manuale" }, "misura sconosciuta = la dà l'admin");
  assert.equal(v.prezzo, null, "senza prezzo = solo da vincere");
  // i titoli non entrano nei bundle, e niente soldi veri o monete dentro
  assert.match(pulisciBundle({ nome: "B", img, prezzo: 10, contenuto: [{ tipo: "oggetto", id: "leggenda" }] })[1], /titoli/);
  assert.match(pulisciBundle({ nome: "B", img, prezzo: 10, contenuto: [{ tipo: "monete", n: 100 }] })[1], /vuoto/);
  assert.match(pulisciBundle({ nome: "B", img, contenuto: [{ tipo: "gettoni", n: 3 }] })[1], /prezzo/);
  // oltre il tetto di spesa del server il premio resterebbe gratis sul telefono: rifiutato subito
  assert.match(pulisciBundle({ nome: "B", img, prezzo: 5001, contenuto: [{ tipo: "gettoni", n: 3 }] })[1], /5000/);
  assert.match(pulisciPremio({ tipo: "medaglia", nome: "Stella", img, prezzo: 5001 })[1], /5000/);
  assert.equal(pulisciPremio({ tipo: "medaglia", nome: "Stella", img, prezzo: 5000 })[0].prezzo, 5000);
});

test("catalogo: immagine di un premio = stile della collezione + sfondo da togliere; skin dall'originale", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  const g = await a.chiama("/api/gestione/aspetto-genera-immagine", { token: ad.token, corpo: { prompt: "una coppa di cristallo con una stella", oggetto: "coppa", rarita: "Leggendaria", larghezza: 1024, altezza: 1024 } });
  assert.equal(g.status, 200, JSON.stringify(g.j));
  assert.match(a.pod[0].prompt, /^an ornate two-handled cup trophy.*crystal cup.*gold accents.*black background/);
  assert.equal(a.pod[0].trasparente, true);
  const base = Buffer.alloc(300, 7).toString("base64");
  await a.chiama("/api/gestione/aspetto-genera-immagine", { token: ad.token, corpo: { prompt: "Nyx con un cappello di Babbo Natale", base, forza: 0.4, trasparente: true } });
  assert.equal(a.pod[1].base, base);
  assert.equal(a.pod[1].forza, 0.4);
  assert.equal(a.pod[1].trasparente, true);
});

test("catalogo: traduzioni nelle 6 lingue", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  const t = await a.chiama("/api/gestione/studio-traduci", { token: ad.token, corpo: { nome: "Coppa di ghiaccio" } });
  assert.equal(t.status, 200);
  assert.deepEqual(t.j.traduzioni.nome, { it: "Coppa di ghiaccio", en: "Ice Cup", es: "Copa de hielo", pt: "Taça de gelo", fr: "Coupe de glace", de: "Eispokal" });
});

test("catalogo fase 2: sfondo animato (immagine + video LTX) e ritratto, a monete", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  // immagine dello sfondo: stile scena, niente sfondo tolto
  await a.chiama("/api/gestione/aspetto-genera-immagine", { token: ad.token, corpo: { prompt: "lago ghiacciato sotto una nebulosa a stella", oggetto: "sfondo", larghezza: 720, altezza: 1280 } });
  assert.match(a.pod[0].prompt, /Vertical phone wallpaper/);
  assert.equal(a.pod[0].trasparente, undefined);
  assert.equal(a.pod[0].larghezza, 720);
  // video: prima in coda, poi pronto
  const v1 = await a.chiama("/api/gestione/studio-genera-video", { token: ad.token, corpo: { immagine: PNG.repeat(20), prompt: "la neve cade" } });
  assert.equal(v1.status, 202, JSON.stringify(v1.j));
  assert.match(a.pod[1].url, /\/v1\/surrexi2\/video$/);
  assert.equal(a.pod[1].altezza, 1024);
  assert.equal(a.pod[1].ciclo, true);
  assert.equal(a.pod[1].secondi, 2.5);
  assert.match(a.pod[1].prompt, /^la neve cade\. Subtle ambient loop/);
  const v2 = await a.chiama("/api/gestione/studio-genera-video", { token: ad.token, corpo: { lavoro: v1.j.lavoro } });
  assert.equal(v2.status, 200);
  assert.equal(v2.j.video, MP4);
  // si carica il video come un'immagine del catalogo; un mp4 passato come immagine no
  const no = await a.chiama("/api/gestione/studio-carica-immagine", { token: ad.token, corpo: { immagine: MP4 } });
  assert.equal(no.status, 400);
  const vid = await a.chiama("/api/gestione/studio-carica-immagine", { token: ad.token, corpo: { video: MP4 } });
  assert.equal(vid.status, 200);
  const img = await carica(a, ad.token);
  const s = await a.chiama("/api/gestione/studio-salva-premio", { token: ad.token, corpo: { voce: { tipo: "sfondo", nome: { it: "Lago d'inverno" }, rarita: "Epica", regola: { misura: "manuale" }, prezzo: 1200, img, video: vid.j.impronta } } });
  assert.equal(s.status, 200, JSON.stringify(s.j));
  const r = await a.chiama("/api/gestione/studio-salva-premio", { token: ad.token, corpo: { voce: { tipo: "ritratto", nome: { it: "Volpe di stelle" }, regola: { misura: "manuale" }, prezzo: 500, img } } });
  assert.equal(r.status, 200, JSON.stringify(r.j));
  for (const id of [s.j.id, r.j.id]) await a.chiama("/api/gestione/studio-stato", { token: ad.token, corpo: { id, stato: "pubblicato" } });
  const m = (await a.chiama("/api/aspetto")).j;
  assert.equal(m.premi[s.j.id].video, vid.j.impronta);
  assert.equal(m.premi[r.j.id].tipo, "ritratto");
  const file = await a.chiama("/api/aspetto/img/" + vid.j.impronta);
  assert.equal(file.status, 200);
  // il video resta anche dopo altre modifiche d'aspetto (pulizia delle immagini)
  await a.chiama("/api/gestione/aspetto-approva", { token: ad.token, corpo: { tipo: "scritta", chiave: "home.titolo", testo: "Ciao" } });
  assert.equal((await a.chiama("/api/aspetto/img/" + vid.j.impronta)).status, 200);
  assert.equal(pulisciPremio({ tipo: "sfondo", nome: "x", img, video: "nonvalido" })[1], "Video dello sfondo non valido.");
});

test("catalogo: immagini dalla A100 su Thunder con id corto (5qbvdn14), non da RunPod", async () => {
  const a = ambiente({ provider: "thunder", id: "5qbvdn14", token: "tok" });
  const ad = await a.giocatore("capo", { admin: true });
  const g = await a.chiama("/api/gestione/aspetto-genera-immagine", { token: ad.token, corpo: { prompt: "una medaglia viola", oggetto: "medaglia" } });
  assert.equal(g.status, 200, JSON.stringify(g.j));
  assert.equal(a.pod[0].url, "https://5qbvdn14-8000.thundercompute.net/v1/surrexi2/immagini");
});
