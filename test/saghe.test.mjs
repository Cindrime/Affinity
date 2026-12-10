// Saghe del Detective (9/12/2026): episodi collegati, caricati come bozze, sbloccati in sequenza.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { SAGHE } from "../eco/saghe.js";

const saga = SAGHE[0];

async function ambiente() {
  const a = crea({ SAGHE_SPENTE: "" });
  const admin = await a.giocatore("capo", { admin: true });
  const lista = async (filtro = "nuovi") => (await a.chiama("/api/gestione/casi?filtro=" + filtro, { token: admin.token })).j.casi;
  const stato = (id, s) => a.chiama("/api/gestione/caso", { token: admin.token, corpo: { id, stato: s } });
  return { a, admin, lista, stato };
}

test("la saga entra nel pannello come 5 bozze, una volta sola, e nessun giocatore la vede", async () => {
  const { a, lista } = await ambiente();
  const nuovi = (await lista()).filter((c) => c.saga);
  assert.equal(nuovi.length, 5);
  assert.deepEqual(nuovi.map((c) => c.saga.episodio).sort(), [1, 2, 3, 4, 5]);
  assert.ok(nuovi.every((c) => c.stato === "nuovo" && c.autore === "saga" && c.saga.totale === 5));
  assert.equal((await lista()).length, 7, "riaprire il pannello non la ricarica");
  assert.equal((await a.chiama("/api/casi")).j.casi.length, 0, "non approvata = non live");
});

test("ogni episodio ha le 6 lingue, stessi sospettati e colpevole, indizi veri e falsi", async () => {
  const { lista } = await ambiente();
  for (const c of (await lista()).filter((x) => x.saga)) {
    assert.deepEqual(Object.keys(c.lingue).sort(), ["de", "en", "es", "fr", "pt"], c.titolo);
    assert.equal(c.capitoli.length, 6);
    const ind = c.capitoli.flatMap((x) => x.indizi);
    assert.ok(ind.filter((i) => i.vero).length >= 3 && ind.filter((i) => !i.vero).length >= 2);
    for (const l of Object.values(c.lingue)) { assert.equal(l.colpevole, c.colpevole); assert.equal(l.capitoli.length, 6); assert.ok(l.saga.epilogo.length > 50); }
  }
});

test("sblocco in sequenza: l'episodio 2 arriva solo dopo che anche l'1 è approvato, e in ordine", async () => {
  const { a, lista, stato } = await ambiente();
  const ep = Object.fromEntries((await lista()).filter((c) => c.saga).map((c) => [c.saga.episodio, c.id]));
  await stato(ep[2], "ok");
  assert.equal((await a.chiama("/api/casi?lingua=it")).j.casi.length, 0, "senza l'episodio 1 il 2 non si vede");
  await stato(ep[1], "ok"); await stato(ep[4], "ok");
  const it = (await a.chiama("/api/casi?lingua=it")).j.casi;
  assert.deepEqual(it.map((c) => c.saga.episodio), [1, 2], "il 4 aspetta il 3");
  assert.equal(it[0].titolo, "La caduta del Corvo");
  const de = (await a.chiama("/api/casi?lingua=de")).j.casi;
  assert.deepEqual(de.map((c) => c.titolo), ["Der Sturz des Raben", "Der Rabe stirbt nie"]);
  assert.equal(de[0].saga.titolo, "Das Vermächtnis des Raben");
  // build già uscite (senza ?lingua): ogni episodio una volta per lingua, stesso id
  const tutti = (await a.chiama("/api/casi")).j.casi;
  assert.equal(tutti.length, 12);
  assert.ok(tutti.filter((c) => c.lingua === "pt").every((c) => !c.linguaTesto), "portoghese vero, non il ripiego inglese");
});

test("Segnala su un episodio: resta una nota, non va a Mira e non esce dalle bozze", async () => {
  const { a, admin, lista } = await ambiente();
  const c = (await lista()).find((x) => x.tipo === "mistero");
  const r = await a.chiama("/api/gestione/caso-segnala", { token: admin.token, corpo: { id: c.id, dove: "Capitolo 2", motivo: "orario sbagliato" } });
  assert.equal(r.status, 200);
  const dopo = (await lista()).find((x) => x.id === c.id);
  assert.equal(dopo.stato, "nuovo");
  assert.equal(dopo.segnalati.at(-1).motivo, "orario sbagliato");
  assert.equal((await a.chiama("/api/casi-da-rivedere?k=segreto-di-prova")).j.casi.length, 0);
});

test("misteri: due casi senza colpevole, nascosti alle app vecchie, visibili con ?tipi=mistero", async () => {
  const { a, lista, stato } = await ambiente();
  const m = (await lista()).filter((c) => c.tipo === "mistero");
  assert.deepEqual(m.map((c) => c.titolo).sort(), ["La ricetta firmata due volte", "La voce delle 18:12"]);
  for (const c of m) {
    assert.ok(!c.saga && c.autore === "saga" && c.colpevole === "");
    assert.equal(c.spiegazioni.filter((s) => s.vera).length, 1);
    assert.ok(c.domanda && c.epilogo.length > 50 && c.capitoli.length === 5);
    assert.deepEqual(Object.keys(c.lingue).sort(), ["de", "en", "es", "fr", "pt"]);
    for (const l of Object.values(c.lingue)) assert.equal(l.spiegazioni.length, c.spiegazioni.length);
    await stato(c.id, "ok");
  }
  assert.equal((await a.chiama("/api/casi?lingua=it")).j.casi.length, 0, "app vecchia: niente misteri");
  const it = (await a.chiama("/api/casi?lingua=it&tipi=mistero")).j.casi;
  assert.equal(it.length, 2);
  const pt = (await a.chiama("/api/casi?lingua=pt&tipi=mistero")).j.casi;
  assert.ok(pt.some((c) => c.titolo === "A voz das 18h12" && c.spiegazioni.filter((x) => x.vera).length === 1));
});

test("un mistero con le spiegazioni sbagliate non entra", async () => {
  const { pulisciMistero } = await import("../eco/saghe.js");
  assert.equal(pulisciMistero({ tipo: "mistero", spiegazioni: [{ testo: "a", vera: true }, { testo: "b", vera: true }, { testo: "c" }] }).tipo, "rotto");
  assert.deepEqual(pulisciMistero({}), {});
});

test("episodio rivisto (versione più alta): stesso id, torna «Da approvare» anche se era approvato", async () => {
  const { a, lista, stato } = await ambiente();
  const ep1 = (await lista()).find((c) => c.saga && c.saga.episodio === 1);
  await stato(ep1.id, "ok");
  assert.equal((await a.chiama("/api/casi?lingua=it")).j.casi.length, 1);
  const e = saga.episodi.find((x) => x.episodio === 1), prima = e.versione;
  e.versione = (prima || 1) + 1;
  try {
    const nuovi = (await lista()).filter((c) => c.saga);
    const r = nuovi.find((c) => c.saga.episodio === 1);
    assert.equal(nuovi.length, 5, "nessun doppione");
    assert.equal(r.id, ep1.id, "stesso id");
    assert.equal(r.stato, "nuovo");
    assert.equal((await a.chiama("/api/casi?lingua=it")).j.casi.length, 0, "non più live finché non lo riapprovi");
    assert.equal((await lista()).filter((c) => c.saga).length, 5, "riaprire il pannello non lo ricarica di nuovo");
  } finally { e.versione = prima; }
});
