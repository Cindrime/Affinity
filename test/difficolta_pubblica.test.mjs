import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("difficoltà pubblica: stima, livello provvisorio e livello confermato", async () => {
  const a = crea();
  await a.R.ctx.storage.put({
    "pd:paroladue": { g: 2, v: 2, i: 2, t: 2, n2: 2, p1: 2 },
    "pd:parolatre": { g: 3, v: 3, i: 3, t: 3, n2: 3, p1: 3 },
    "pd:parolanove": { g: 29, v: 29, i: 29, t: 29, n2: 29, p1: 29 },
    "pd:paroladieci": { g: 30, v: 30, i: 30, t: 30, n2: 30, p1: 30 },
  });

  const chiama = (lingua, opzioni = "") =>
    a.chiama("/api/difficolta?lingua=" + lingua + opzioni, {
      intestazioni: { "accept-language": lingua },
    });
  const prima = await chiama("en");
  assert.equal(prima.status, 200);
  assert.ok(Number.isFinite(Date.parse(prima.j.quando)));
  assert.deepEqual(prima.j, {
    quando: prima.j.quando,
    partenza: { paroladue: "normal" },
    parole: {
      parolatre: { g: 3, v: 3, i: 1, livello: "normal", provvisorio: true },
      parolanove: { g: 29, v: 29, i: 1, livello: "normal", provvisorio: true },
      paroladieci: { g: 30, v: 30, i: 1, livello: "easy" },
    },
  });

  assert.deepEqual(await chiama("pt-BR"), prima);
  assert.deepEqual(await chiama("zz", "&dettagli="), prima);
  const dettagli = await chiama("fr", "&dettagli=1");
  assert.equal(dettagli.status, 200);
  assert.equal(dettagli.j.quando, prima.j.quando);
  assert.equal(dettagli.j.regole.minimo, 30);
  assert.equal(dettagli.j.parole.paroladue.provvisorio, true);
  assert.equal(dettagli.j.parole.paroladieci.primo, 100);
});

test("difficoltà: parte dal solutore di Mira, dopo 30 partite la decidono i giocatori, l'interruttore la ferma", async () => {
  const a = crea(), st = a.R.ctx.storage;
  const pd = (g, v, medi) => ({ g, v, i: g * medi, t: g, n2: g, p1: 0 });
  await st.put({
    "q:000000001": { id: "aehtra-1", parola: "liuto", difficolta: "expert", solutore: { it: null }, stato: "ok" },
    // senza italiano: le partite arrivano con la parola comune
    "q:000000002": { id: "aehtra-2", lingua: "en", parola: "flute", parolaIt: "flauto", difficolta: "hard", solutore: { en: 5 }, stato: "ok" },
    "q:000000003": { id: "aehtra-3", parola: "cetra", difficolta: "easy", solutore: { it: 2 }, stato: "ok" },
    "pd:cetra": pd(40, 8, 4.5), "pd:arpa": pd(40, 36, 2), "pd:oboe": pd(40, 28, 3.5), "pd:tuba": pd(40, 22, 3), "pd:gong": pd(12, 0, 5),
  });
  const livelli = async () => {
    const { j } = await a.chiama("/api/difficolta?dettagli=1");
    return Object.fromEntries(["liuto", "flauto", "cetra", "arpa", "oboe", "tuba", "gong"].map((p) => [p, j.parole[p].livello]));
  };
  assert.deepEqual(await livelli(), { liuto: "expert", flauto: "hard", cetra: "expert", arpa: "easy", oboe: "normal", tuba: "hard", gong: "normal" });
  await st.put("cfg:difficolta-giocatori:v1", { version: 1, attivo: false });
  assert.deepEqual(await livelli(), { liuto: "expert", flauto: "hard", cetra: "easy", arpa: "normal", oboe: "normal", tuba: "normal", gong: "normal" }, "vale subito, senza aspettare la cache");
});

test("eliminare un enigma con un tocco: il motivo resta per Mira", async () => {
  const a = crea(), st = a.R.ctx.storage;
  for (const [n, motivo] of [[1, "Troppo facile"], [2, "Sbagliato. la data è un'altra"], [3, "Brutto"], [4, "doppione"]]) {
    await st.put("q:" + String(n).padStart(9, "0"), { id: "aehtra-" + n, parola: "parola" + n, indizi: ["a", "b", "c", "d", "e"], stato: "nuovo" });
    const r = await a.R.fetch(new Request("https://x/api/enigmi-elimina", { method: "POST", body: JSON.stringify({ id: "aehtra-" + n, motivo }) }));
    assert.equal(r.status, 200);
  }
  const { eliminati } = await (await a.R.fetch(new Request("https://x/api/enigmi-da-rivedere"))).json();
  assert.deepEqual(eliminati.map((x) => [x.tipo, x.nota]), [["facile", undefined], ["sbagliato", "la data è un'altra"], ["brutto", undefined], ["altro", "doppione"]]);
  assert.equal(eliminati[0].indizi.length, 5);
});
