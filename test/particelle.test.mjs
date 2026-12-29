import test from "node:test";
import assert from "node:assert/strict";
import { readFile, readdir } from "node:fs/promises";
import { compostoNoto, elencoComposti, LINGUE_COMPOSTI, percentualeTesto, PEZZO_SOLUZIONE } from "../eco/composti.js";
import { enigmi, formeIn, inLingua, rispostaEsatta } from "../eco/percorsi.js";

// «to whisper» (29/12/2026): le stesse prove dell'app (packages/motore_gioco/test/particelle_test.dart) sul server.
const root = new URL("../", import.meta.url);
const env = {
  ASSETS: { fetch: async (req) => { try { return new Response(await readFile(new URL(new URL(req.url).pathname.slice(1), root))); } catch { return new Response(null, { status: 404 }); } } },
  ASPETTO: { idFromName: () => "aspetto", get: () => ({ fetch: async () => Response.json({ regole: {} }) }) },
};
const davanti = {
  it: ["il ", "lo ", "la ", "i ", "gli ", "le ", "un ", "uno ", "una ", "l'", "un'", "l’", "l' "], en: ["to ", "the ", "a ", "an "],
  es: ["el ", "la ", "los ", "las ", "un ", "una ", "se "], pt: ["o ", "a ", "os ", "as ", "um ", "uma ", "se "],
  fr: ["le ", "la ", "les ", "un ", "une ", "des ", "se ", "l'", "s'", "l’"], de: ["der ", "die ", "das ", "ein ", "eine ", "zu ", "sich "],
};
const importati = [];
for (const f of (await readdir(new URL("strumenti/mira_import/enigmi/", root))).filter((x) => x.includes("2026-12-2"))) {
  const j = JSON.parse(await readFile(new URL("strumenti/mira_import/enigmi/" + f, root)));
  importati.push(...(Array.isArray(j) ? j : Object.values(j).find(Array.isArray)));
}

for (const l of LINGUE_COMPOSTI) test(`particelle ${l}: ogni soluzione, in ogni scrittura`, () => {
  const liste = [...[...enigmi.values()].filter((e) => l === "it" || inLingua(e, l) !== e).map((e) => formeIn(e, l)),
    ...importati.map((x) => x.lingue?.[l]?.accettate).filter((x) => x?.length)];
  let casi = 0; const rotti = [];
  for (const forme of liste) for (const p of forme) {
    const s = new Set([p, p.toUpperCase(), ` ${p} `, ...davanti[l].flatMap((d) => [d + p, d.toUpperCase() + p.replace(/ /g, "-")]),
      p.replace(/ /g, ""), p.replace(/ /g, "-"), p.replace(/-/g, " "), p.replace(/-/g, ""), p.replace(/'/g, "’")]);
    for (const t of s) { casi++; if (!rispostaEsatta(forme, t, l)) rotti.push(`${t} (${p})`); }
  }
  console.log(`${l}: ${liste.length} soluzioni, ${casi} scritture, ${rotti.length} non riconosciute`, rotti.slice(0, 20));
  assert.ok(liste.length > 1000);
  assert.deepEqual(rotti, []);
});

test("particelle: come tentativo vale la parola sola; verbi con particella; due parole qualsiasi no", async () => {
  const voti = { whisper: 33, give: 21, andare: 12, waschen: 44 };
  const valuta = async (p) => voti[p] ?? null;
  const v = (l, t, esatta) => percentualeTesto(env, l, null, t, valuta, esatta);
  assert.equal(await v("en", "To whisper"), 33);
  assert.equal(await v("en", "give up"), 21);
  assert.equal(await v("en", "to give up"), 21);
  assert.equal(await v("en", "give up", (p) => p === "give"), PEZZO_SOLUZIONE);
  assert.equal(await v("it", "andare via"), 12);
  assert.equal(await v("de", "sich waschen"), 44);
  assert.equal(await v("en", "whisper give"), null);
  assert.equal(await compostoNoto(env, "en", "to whisper"), true);
  assert.equal(await compostoNoto(env, "en", "whisper give"), false);
  assert.ok((await elencoComposti(env, "en")).has("fallinlove"));
  assert.equal(rispostaEsatta(["papà"], "il papa", "it"), false);
  assert.equal(rispostaEsatta(["to whisper"], "whisper", "en"), true);
});

test("particelle: nome e cognome in ogni lingua", () => {
  for (const l of LINGUE_COMPOSTI) for (const n of ["Lionel Messi", "Shaquille O'Neal", "Jean-Paul Sartre", "J.R.R. Tolkien", "Zlatan Ibrahimović", "Søren Kierkegaard", "Björn Borg", "Gabriel García Márquez"])
    for (const t of [n, n.toUpperCase(), n.replace(/\./g, ""), n.replace(/[ .'-]/g, ""), n.replace(/ /g, "-"), n.replace(/-/g, " "), n.replace(/ø/g, "o").normalize("NFD").replace(/[\u0300-\u036f]/g, "")])
      assert.ok(rispostaEsatta([n], t, l), l + " " + t);
});
