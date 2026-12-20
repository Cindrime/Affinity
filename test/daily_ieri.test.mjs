import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { dailyCatalogo, ieri, riepilogo, riassumi } from "../eco/daily_ieri.js";

const giorno = "2026-03-29"; // prima giornata da 23 ore, ora legale in Italia
const chiusura = Date.parse("2026-03-29T22:00:00Z");
const base = { lingua: "it", enigma: "aehtra-1", risolta: true, tentativi: 6, indizi: 2, secondi: 30,
  piste: ["bicchiere", "pane", "candela", "roma", "nome libero"] };
const indizi = ["uno", "due", "tre", "quattro", "cinque"];
const lingue = Object.fromEntries(Object.entries({ it: "candela", en: "candle", es: "vela", fr: "bougie", pt: "vela", de: "kerze" })
  .map(([l, parola]) => [l, { accettate: [parola], indizi }]));
const enigma = { id: base.enigma, parola: "candela", indizi, lingue };
const invia = (a, token, corpo = base) => a.chiama("/api/daily/esito", { token, corpo });
const leggi = (a, query = "") => a.chiama("/api/daily/ieri" + query);
const aggregati = st => [...st.mem].filter(([k]) => k.startsWith("daily-ieri:")).map(([, v]) => v);

async function prepara(t) {
  t.mock.timers.enable({ apis: ["Date"], now: chiusura - 1 });
  const a = crea();
  await a.R.ctx.storage.put({ ["dy:" + giorno]: enigma.id, "q:000000001": enigma });
  return a;
}

test("Daily di ieri: identità verificata, classifica invariata, un solo contributo per account, raccolta chiusa a mezzanotte", async t => {
  const a = await prepara(t), st = a.R.ctx.storage;
  const { token } = await a.giocatore("stella12");
  assert.equal((await invia(a, token)).j.posizione, 1);
  assert.equal((await invia(a, token, { ...base, lingua: "en", piste: ["bread"] })).j.ripetuta, true);
  const ospite = await invia(a, null, { ...base, chi: "@prova", accountDaily: "falso", dispositivo: "ospite-telefono-11" });
  assert.equal(ospite.j.su, 2);
  assert.equal(ospite.j.primi.some(p => p.chi === "ospite"), true);
  const altro = await a.giocatore("luminosa12");
  assert.ok((await invia(a, altro.token, { ...base, enigma: "inventato" })).j.sospetto);
  assert.deepEqual(aggregati(st), [{ giorno, enigma: enigma.id, parola: "candela",
    totale: 1, primi: 0, frequenze: { bicchiere: 1, pane: 1 } }]);
  assert.equal(JSON.stringify([...st.mem]).includes("nome libero"), false);
  assert.deepEqual((await leggi(a, "?giorno=" + giorno)).j, { giorno: "2026-03-28", lingua: "it", disponibile: false });
  t.mock.timers.tick(1);
  assert.deepEqual((await leggi(a)).j, { giorno, lingua: "it", disponibile: false });
  assert.equal((await a.chiama("/api/daily/ieri", { corpo: {} })).status, 405);
});

test("20 account, ciascuna pista conta una sola volta e resta privata sotto le due soglie", async t => {
  const a = await prepara(t), st = a.R.ctx.storage;
  const partecipa = (i, lingua = "it") => riassumi(st, a.env, giorno, {
    ...base, accountDaily: "utente-" + i, lingua,
    ...((i % 20) < 5
      ? { tentativi: 1, piste: [] }
      : { tentativi: 9, piste: ["pane", "pane", "candela", "bread", "prova123", "luca", i < 9 ? "torta" : "caffè"] }),
  }, enigma, () => giorno);
  await Promise.all(Array.from({ length: 19 }, (_, i) => partecipa(i)));
  assert.equal((await riepilogo(st, a.env, "2026-03-30", "it")).disponibile, false);
  await Promise.all([partecipa(19), partecipa(19), partecipa(19)]);
  await partecipa(19, "en"); // cambio di lingua senza cambiare giocatore
  assert.equal(aggregati(st).length, 1);
  await Promise.all(Array.from({ length: 20 }, (_, i) => partecipa(i + 20, "en")));
  assert.equal((await leggi(a, "?giorno=" + giorno)).j.disponibile, false);
  t.mock.timers.tick(1);
  assert.deepEqual((await leggi(a, "?lingua=it&giorno=2026-01-01")).j, {
    giorno, lingua: "it", disponibile: true, enigma: "aehtra-1", parola: "candela", totale: 20,
    primoColpo: 25, piste: [{ parola: "pane", percentuale: 75 }, { parola: "caffè", percentuale: 55 }],
  });
  assert.deepEqual((await leggi(a, "?lingua=en-GB")).j, {
    giorno, lingua: "en", disponibile: true, enigma: "aehtra-1", parola: "candle", totale: 20,
    primoColpo: 25, piste: [{ parola: "bread", percentuale: 75 }],
  });
  assert.equal((await leggi(a, "?lingua=de")).j.disponibile, false);
  t.mock.timers.tick(86400000);
  assert.equal((await leggi(a)).j.disponibile, false);
});

test("Catalogo di riserva, singolo primo colpo e percentuali quasi unanimi protetti", async () => {
  const a = crea(), st = a.R.ctx.storage;
  const e = dailyCatalogo(giorno);
  // Giorno 87 dell'ordine Daily, una volta sottratti gli enigmi Solo.
  assert.equal(e.id, "gen-581d2e1415f3564af1a6");
  assert.equal(ieri("2028-03-01"), "2028-02-29");
  assert.equal(ieri("2027-01-01"), "2026-12-31");
  for (let i = 0; i < 21; i++) {
    await riassumi(st, a.env, giorno, {
      ...base, accountDaily: i + 1, lingua: "fr", enigma: i === 20 ? "id-faux" : e.id,
      tentativi: i === 0 ? 1 : 3, piste: i === 0 ? [] : i <= 7 ? ["pain", "café"] : ["pain"],
    }, null, () => giorno);
  }
  assert.deepEqual(await riepilogo(st, a.env, "2026-03-30", "fr"), {
    giorno, lingua: "fr", enigma: e.id, parola: "trompette", totale: 20, disponibile: true,
    primoColpo: null, piste: [{ parola: "café", percentuale: 35 }],
  });
});

test("Interruttore e manifesto indisponibile: niente aggregazione o pubblicazione, classifica intatta", async t => {
  const a = await prepara(t), st = a.R.ctx.storage;
  let guasto = false;
  a.env.ASPETTO = { idFromName: () => 1, get: () => ({ fetch() {
    if (guasto) throw new Error("offline");
    return Response.json({ regole: { "funzioni.daily_ieri": { valore: false } } });
  } }) };
  for (const [i, nick] of ["aurora54", "coma78"].entries()) {
    guasto = i === 1;
    const { token } = await a.giocatore(nick);
    assert.equal((await invia(a, token)).j.su, i + 1);
  }
  assert.deepEqual(aggregati(st), []);
  await st.put("daily-ieri:" + ((Date.parse(giorno) / 86400000) % 2) + ":it",
    { giorno, enigma: enigma.id, parola: "candela", totale: 20, primi: 5, frequenze: {} });
  t.mock.timers.tick(1);
  assert.equal((await leggi(a)).j.disponibile, false);
  guasto = false;
  assert.equal((await leggi(a)).j.disponibile, false);
  delete a.env.ASPETTO;
  assert.equal((await leggi(a)).j.disponibile, true);
});
