// Casi del Detective in più lingue (8/12/2026): stesso caso, versioni per lingua, ripiego sull'inglese.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { crea } from "./ambiente.mjs";

const traduzioni = JSON.parse(readFileSync(new URL("../contenuti/casi-lingue.json", import.meta.url), "utf8"));
const K = "segreto-di-prova";

// il caso italiano «finto» ha la stessa forma di quello tradotto (stessi nomi, colpevole e capitoli)
const italiano = (en) => ({
  ...en, titolo: en.originale, tema: "Un luogo",
  capitoli: en.capitoli.map((c, i) => ({ ...c, testo: "Capitolo " + (i + 1) + " in italiano con una ___.", parola: "candela" })),
});

async function ambiente(file = traduzioni) {
  const a = crea();
  a.env.ASSETS = { fetch: async (r) => new URL(r.url).pathname === "/contenuti/casi-lingue.json" ? Response.json(file) : new Response("{}") };
  const admin = await a.giocatore("capo", { admin: true });
  const casi = [...traduzioni.map(italiano), { ...italiano(traduzioni[0]), titolo: "Un caso solo italiano" }];
  const su = await a.chiama("/api/casi?k=" + K, { corpo: casi });
  assert.equal(su.j.salvati, 6, JSON.stringify(su.j));
  for (const c of (await a.chiama("/api/gestione/casi", { token: admin.token })).j.casi)
    assert.equal((await a.chiama("/api/gestione/caso", { token: admin.token, corpo: { id: c.id, stato: "ok" } })).status, 200);
  return a;
}

test("build già uscite: ogni lingua dell'app vede ogni caso una volta sola, nella lingua giusta", async () => {
  const a = await ambiente();
  const tutti = (await a.chiama("/api/casi")).j.casi;
  // la vetrina dell'app tiene solo i casi con «lingua» uguale a quella del giocatore
  const vetrina = (l) => tutti.filter((x) => (x.lingua ?? "it") === l);
  const it = vetrina("it");
  assert.equal(it.length, 6);
  assert.ok(it.some((x) => x.titolo === "Il codice sparito nel temporale"));
  assert.ok(it.every((x) => !/The /.test(x.titolo)), "agli italiani niente casi in inglese");
  for (const l of ["en", "es", "pt", "fr", "de"]) {
    const v = vetrina(l);
    assert.equal(v.length, 5, l + ": i 5 casi tradotti, non quello solo italiano");
    assert.equal(new Set(v.map((x) => x.id)).size, 5);
    assert.ok(v.some((x) => x.titolo === "The Codex That Vanished in the Storm"), l);
    if (l !== "en") assert.ok(v.every((x) => x.linguaTesto === "en"), "ripiego sull'inglese");
  }
  // stesso caso = stesso id (copertina, «già letto» e progressi condivisi tra le lingue)
  const libro = tutti.filter((x) => x.titolo === "The Codex That Vanished in the Storm" || x.titolo === "Il codice sparito nel temporale");
  assert.equal(new Set(libro.map((x) => x.id)).size, 1);
  // il caso inglese è quello del file: colpevole, parole nascoste, indizi veri e falsi
  const en = vetrina("en").find((x) => x.titolo === "The Codex That Vanished in the Storm");
  assert.equal(en.colpevole, "Livia Marchesi");
  assert.deepEqual(en.capitoli.map((c) => c.parola), ["roof", "phone", "candle", "stain"]);
  assert.deepEqual(en.capitoli.map((c) => c.indizi.map((i) => i.vero)), traduzioni[0].capitoli.map((c) => c.indizi.map((i) => i.vero)));
  assert.ok(en.capitoli.every((c) => c.testo.split("___").length === 2));
  assert.equal(en.lingue, undefined); assert.equal(en.originale, undefined);
});

test("build future: ?lingua= dà un libro per caso, con ripiego inglese", async () => {
  const a = await ambiente();
  const per = async (l) => (await a.chiama("/api/casi?lingua=" + l)).j.casi;
  assert.equal((await per("it")).length, 6);
  const fr = await per("fr");
  assert.equal(fr.length, 5); assert.ok(fr.every((x) => x.lingua === "fr" && x.linguaTesto === "en"));
  assert.equal((await per("en")).every((x) => x.linguaTesto === undefined), true);
  assert.equal((await per("pt-BR")).length, 5, "pt-BR = pt");
});

test("una traduzione che non racconta lo stesso caso non arriva ai giocatori", async () => {
  const rotta = traduzioni.map((x, i) => (i === 1 ? { ...x, colpevole: x.sospettati[0].nome === x.colpevole ? x.sospettati[1].nome : x.sospettati[0].nome } : x));
  const a = await ambiente(rotta);
  const en = (await a.chiama("/api/casi?lingua=en")).j.casi;
  assert.equal(en.length, 4);
  const stato = (await a.chiama("/api/casi-lingue")).j;
  assert.equal(stato.file.filter((x) => x.attiva).length, 4);
  assert.equal(stato.file.find((x) => !x.attiva).motivo, "colpevole diverso dall'originale");
});

test("le traduzioni future arrivano col token e compaiono da sole (spagnolo)", async () => {
  const a = await ambiente();
  const es = { ...traduzioni[2], lingua: "es", titolo: "La caja del refugio" };
  assert.equal((await a.chiama("/api/casi-lingua", { corpo: [es] })).status, 403);
  const r = await a.chiama("/api/casi-lingua?k=" + K, { corpo: [es, { ...es, originale: "Nessuno" }, { ...es, lingua: "xx" }] });
  assert.deepEqual(r.j.esiti.map((x) => x.salvato), [true, false, false], JSON.stringify(r.j));
  const v = (await a.chiama("/api/casi?lingua=es")).j.casi;
  assert.ok(v.some((x) => x.titolo === "La caja del refugio" && x.linguaTesto === undefined));
  assert.equal(v.filter((x) => x.linguaTesto === "en").length, 4, "gli altri restano in inglese");
  assert.equal((await a.chiama("/api/casi?lingua=it")).j.casi.filter((x) => x.titolo === "La cassetta del rifugio").length, 1);
});

test("testi rivisti sul posto: il caso resta approvato, cambia solo il testo, in tutte le lingue", async () => {
  const a = await ambiente();
  const admin = await a.giocatore("capo2", { admin: true });
  const prima = (await a.chiama("/api/gestione/casi?filtro=tutti", { token: admin.token })).j.casi.find((c) => c.titolo === "Il codice sparito nel temporale");
  const en = traduzioni.find((x) => x.originale === "Il codice sparito nel temporale");
  const nuovo = { ...italiano(en), intro: "Introduzione rivista.", capitoli: italiano(en).capitoli.map((c, i) => ({ ...c, testo: "Rivisto " + (i + 1) + " con una ___." })) };
  const tr = (lingua, t) => ({ ...en, lingua, titolo: t, intro: "Revised intro " + lingua, capitoli: en.capitoli.map((c, i) => ({ ...c, testo: "Revised " + (i + 1) + " with a ___ " + lingua })) });
  const corpo = [{ id: prima.id, caso: nuovo, traduzioni: ["en", "es", "pt", "fr", "de"].map((l) => tr(l, "Titolo " + l)) }];
  assert.equal((await a.chiama("/api/casi-testo", { corpo })).status, 403);
  const r = await a.chiama("/api/casi-testo?k=" + K, { corpo });
  assert.deepEqual(r.j.esiti.map((x) => [x.salvato, x.stato]), [[true, "ok"]], JSON.stringify(r.j));
  const dopo = (await a.chiama("/api/gestione/casi?filtro=tutti", { token: admin.token })).j.casi.find((c) => c.id === prima.id);
  assert.equal(dopo.stato, "ok"); assert.equal(dopo.intro, "Introduzione rivista.");
  assert.equal(dopo.storia.at(-1).prima.intro, prima.intro, "vecchio testo salvato");
  for (const l of ["it", "en", "es", "pt", "fr", "de"]) {
    const v = (await a.chiama("/api/casi?lingua=" + l)).j.casi.find((x) => x.id === prima.id);
    assert.ok(v, l); assert.equal(v.intro, l === "it" ? "Introduzione rivista." : "Revised intro " + l);
    assert.equal(v.linguaTesto, undefined, l + ": nessun ripiego");
  }
  // colpevole cambiato = rifiutato, niente cambia
  const male = await a.chiama("/api/casi-testo?k=" + K, { corpo: [{ id: prima.id, caso: { ...nuovo, colpevole: nuovo.sospettati.find((s) => s.nome !== nuovo.colpevole).nome }, traduzioni: [] }] });
  assert.equal(male.j.esiti[0].salvato, false);
});
