import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { compostiHttp, compostoNoto, elencoComposti, LINGUE_COMPOSTI, percentualeTesto, PEZZO_SOLUZIONE, piana } from "../eco/composti.js";
import { enigmi, formeIn, rispostaEsatta } from "../eco/percorsi.js";
import { valutaIpotesi } from "../eco/utenti.js";
import { INTERRUTTORI } from "../eco/interruttori.js";

// Parole composte scritte con lo spazio (eco/composti.js, data/composti/<lingua>.json)
const root = new URL("../", import.meta.url);
const assets = { fetch: async (req) => { try { return new Response(await readFile(new URL(new URL(req.url).pathname.slice(1), root))); } catch { return new Response(null, { status: 404 }); } } };
const aspetto = (regole = {}) => ({ idFromName: () => "aspetto", get: () => ({ fetch: async () => Response.json({ regole }) }) });
const acceso = { ASSETS: assets, ASPETTO: aspetto() };
const senzaStime = { ASSETS: { fetch: assets.fetch }, ASPETTO: aspetto({ "funzioni.affinita_stime": { valore: false } }) };
const spento = { ASSETS: assets, ASPETTO: aspetto({ "funzioni.parole_composte": { valore: false } }) };
const esempi = { it: "libero professionista", en: "driver's license", es: "luna de miel", pt: "lua de mel", fr: "lune de miel", de: "schwarzer tee" };

test("composti: elenco sano in tutte le lingue, stessa versione, grafia scrivibile", async () => {
  const versioni = new Set();
  for (const l of LINGUE_COMPOSTI) {
    const j = JSON.parse(await readFile(new URL(`data/composti/${l}.json`, root)));
    versioni.add(j.versione);
    assert.ok(j.voci.length > 2000, l);
    assert.equal(new Set(j.voci.map(piana)).size, j.voci.length, l + ": doppioni");
    for (const v of j.voci) assert.ok(/[ '-]/.test(v) && v === v.toLowerCase().normalize("NFC") && v.length <= 40, l + " " + v);
    assert.ok(j.voci.includes(esempi[l]), esempi[l]);
  }
  assert.equal(versioni.size, 1);
  assert.ok(INTERRUTTORI.some((x) => x.chiave === "funzioni.parole_composte" && x.predefinito === true));
});

test("composti: con spazio, attaccato, con trattino e senza accenti è la stessa parola, col voto più alto dei pezzi", async () => {
  const voti = { libero: 12, professionista: 74 };
  const valuta = async (p) => voti[p] ?? null;
  for (const t of ["libero professionista", "Liberoprofessionista", "libero-professionista", " libero  professionista "])
    assert.equal(await percentualeTesto(acceso, "it", null, t, valuta), 74, t);
  assert.equal(await percentualeTesto(acceso, "it", null, "gatto professionista", valuta), null); // non è un composto
  assert.equal(await percentualeTesto(acceso, "it", null, "professionista", valuta), 74);
  assert.equal(await percentualeTesto(acceso, "it", null, "porta foglio", async (p) => p === "portafoglio" ? 40 : null), 40);
  assert.equal(await percentualeTesto(acceso, "it", null, "luna di miele", async () => 3, (p) => p === "luna"), PEZZO_SOLUZIONE);
  assert.equal(await percentualeTesto(spento, "it", null, "libero professionista", valuta), null);
  for (const l of LINGUE_COMPOSTI) {
    assert.equal(await compostoNoto(acceso, l, piana(esempi[l])), true, l);
    assert.equal(await compostoNoto(spento, l, esempi[l]), false, l);
  }
  assert.ok((await elencoComposti(acceso, "it")).size > 2000);
});

test("composti: il voto proprio nelle tabelle dell'enigma vince sui pezzi", async () => {
  const testa = { formato: 1, versione: "x", lingua: "it", parti: 128, scala: 0, tetto: 30, nuove: { "buco nero": "nero" } };
  const env = { ASPETTO: aspetto(), ASSETS: { fetch: async (req) => {
    const p = new URL(req.url).pathname;
    if (p.endsWith("/it/testa.json")) return Response.json(testa);
    if (p.includes("/mira-srv/it/p")) return Response.json({ prova: "\nlibero professionista\t8700\nlibero\t100" });
    return assets.fetch(req);
  } } };
  const viste = [];
  await percentualeTesto(env, "it", "prova", "liberoprofessionista", async (p) => { viste.push(p); return 1; });
  await percentualeTesto(env, "it", "prova", "buconero", async (p) => { viste.push(p); return 1; });
  assert.deepEqual(viste, ["libero professionista", "buco nero"]);
});

test("composti: le soluzioni si accettano comunque scritte, in 6 lingue", () => {
  let n = 0;
  for (const e of enigmi.values()) for (const l of LINGUE_COMPOSTI) for (const f of formeIn(e, l).filter((x) => /[ '-]/.test(x))) {
    for (const t of [f, f.replace(/[ '-]/g, ""), f.replace(/-/g, " "), piana(f)]) assert.ok(rispostaEsatta(formeIn(e, l), t, l), `${l} ${f} ← ${t}`);
    n++;
  }
  assert.ok(n > 40, String(n));
  assert.equal(rispostaEsatta(["papà"], "papa"), false);
  assert.equal(rispostaEsatta(["papà"], "pa pà"), true);
  assert.equal(rispostaEsatta(["buco nero"], "buco"), false);
  assert.equal(rispostaEsatta(["buco nero"], "-"), false);
});

test("composti: partita vera in italiano", async () => {
  const e = [...enigmi.values()].find((x) => x.parola === "candela");
  // Senza un voto suo vale il più alto dei pezzi; con la tabella delle stime ha il suo, uguale comunque lo si scriva.
  const { punteggio, esatta } = await valutaIpotesi(senzaStime, e, "lampada da tavolo");
  assert.equal(esatta, false);
  assert.equal(punteggio, Math.max((await valutaIpotesi(senzaStime, e, "lampada")).punteggio, (await valutaIpotesi(senzaStime, e, "tavolo")).punteggio));
  const suo = (await valutaIpotesi(acceso, e, "lampada da tavolo")).punteggio;
  assert.ok(suo > 0 && suo < 100);
  assert.equal((await valutaIpotesi(acceso, e, "lampadadatavolo")).punteggio, suo);
  assert.equal((await valutaIpotesi(acceso, e, "gatto tavolo")).punteggio, null);
});

test("composti: rotta dell'elenco per l'app", async () => {
  const chiedi = (p, method = "GET") => compostiHttp(new Request("https://cindrime.eu" + p, { method }), acceso, new URL("https://cindrime.eu" + p));
  const r = await chiedi("/api/composti/it"), j = await r.json();
  assert.equal(r.status, 200); assert.equal(j.lingua, "it");
  assert.equal((await chiedi("/api/composti/it?v=" + j.versione)).status, 204);
  assert.equal((await chiedi("/api/composti/xx")).status, 404);
  assert.equal((await chiedi("/api/composti/it", "POST")).status, 405);
});
