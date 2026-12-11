// Diario di Surrexi nelle 6 lingue (11/12/2026): traduzioni dal cron, lingua dedotta per le build già uscite.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { linguaDaAccept, linguaDaPaese, paginaInLingua, traduciDiario, pulisciImpronte } from "../eco/diario_lingue.js";

const TESTO_IT = "Questa settimana ho imparato che alcune parole si nascondono meglio di altre, e che voi non vi arrendete mai davanti a «albero».";
const TRADUZIONI = {
  inglese: { titolo: "Stubborn words", testo: "This week I learned that some words hide better than others, and that you never give up in front of “tree”." },
  spagnolo: { titolo: "Palabras tercas", testo: "Esta semana aprendí que algunas palabras se esconden mejor que otras, y que nunca os rendís ante «árbol»." },
  "portoghese del Brasile": { titolo: "Palavras teimosas", testo: "Esta semana aprendi que algumas palavras se escondem melhor que outras, e que vocês nunca desistem diante de “árvore”." },
  francese: { titolo: "Mots têtus", testo: "Cette semaine, j'ai appris que certains mots se cachent mieux que d'autres, et que vous n'abandonnez jamais devant « arbre »." },
  tedesco: { titolo: "Sture Wörter", testo: "Diese Woche habe ich gelernt, dass sich manche Wörter besser verstecken als andere und dass ihr vor „Baum“ nie aufgebt." },
};
function aiFinta({ rotta = () => false } = {}) {
  const chiamate = [];
  return {
    chiamate,
    async run(modello, { messages }) {
      const p = messages[0].content;
      chiamate.push({ modello, p });
      if (rotta(modello, p)) throw new Error("modello giù");
      const lingua = Object.keys(TRADUZIONI).find((n) => p.startsWith("Traduci in " + n + " "));
      return { response: JSON.stringify(TRADUZIONI[lingua]) };
    },
  };
}
async function conPagine(a, n = 1) {
  for (let i = 0; i < n; i++) await a.R.ctx.storage.put("di:2026-W4" + i, { settimana: "2026-W4" + i, titolo: "Le parole ostinate", testo: TESTO_IT, quando: "2026-12-0" + (i + 1) + "T18:00:00Z" });
}
const pausa = () => new Promise((r) => setTimeout(r, 20));

test("diario lingue: Accept-Language e paese", () => {
  assert.equal(linguaDaAccept("pt-BR,pt;q=0.9,en;q=0.8"), "pt");
  assert.equal(linguaDaAccept("ja,en-US;q=0.5,de;q=0.7"), "de");
  assert.equal(linguaDaAccept("ja"), null);
  assert.equal(linguaDaPaese("BR"), "pt");
  assert.equal(linguaDaPaese("US"), "en");
  assert.equal(linguaDaPaese("IT"), "it");
  assert.equal(linguaDaPaese("XX"), null);
  assert.equal(paginaInLingua({ titolo: "a", testo: "b", lingue: { en: { titolo: "A", testo: "B" } } }, "fr").testo, "b");
});

test("diario lingue: il cron traduce le pagine vecchie nelle 5 lingue, qualche traduzione per giro", async () => {
  const ai = aiFinta(), a = crea({ AI: ai });
  await conPagine(a, 2);
  const r1 = await a.R.traduciDiario(6);
  assert.deepEqual([r1.tradotte, r1.finito], [6, false]);
  const r2 = await a.R.traduciDiario(10);
  assert.deepEqual([r2.tradotte, r2.finito], [4, true]);
  const p = await a.R.ctx.storage.get("di:2026-W40");
  assert.deepEqual(Object.keys(p.lingue).sort(), ["de", "en", "es", "fr", "pt"]);
  assert.match(ai.chiamate.find((c) => c.p.startsWith("Traduci in portoghese")).p, /Brasile/);
  assert.equal((await a.R.traduciDiario(10)).tradotte, 0, "niente da rifare");
  assert.equal(ai.chiamate.length, 10);
  const stato = await a.chiama("/api/diario-lingue?k=segreto-di-prova");
  assert.deepEqual([stato.j.complete, stato.j.totale], [2, 2]);
  assert.equal((await a.chiama("/api/diario-lingue")).status, 403);
});

test("diario lingue: se un modello sbaglia si usa l'altro; risposte rimaste in italiano scartate; massimo 5 tentativi", async () => {
  const a = crea({ AI: aiFinta({ rotta: (m) => m.includes("mistral") }) });
  await conPagine(a);
  assert.equal((await a.R.traduciDiario(5)).tradotte, 5, "Qwen al posto di Mistral");

  const b = crea({ AI: { run: async () => ({ response: JSON.stringify({ titolo: "x", testo: TESTO_IT }) }) } });
  await conPagine(b);
  for (let i = 0; i < 7; i++) await b.R.traduciDiario(10);
  const p = await b.R.ctx.storage.get("di:2026-W40");
  assert.equal(p.lingue, undefined);
  assert.equal(p.tentativiLingue.en, 5);
  assert.equal((await traduciDiario(b.R.ctx.storage, { run: async () => { throw new Error("mai"); } })).tradotte, 0);
});

test("diario lingue: GET /api/diario senza lingua (build uscite) → stessa forma, lingua dedotta, ripiego italiano", async () => {
  const a = crea({ AI: aiFinta() });
  await conPagine(a);
  await a.R.traduciDiario(10);

  // nessun indizio: italiano come prima
  let r = await a.chiama("/api/diario");
  assert.equal(r.j.pagine[0].testo, TESTO_IT);
  assert.equal(r.j.pagine[0].titolo, "Le parole ostinate");
  assert.equal(r.j.pagine[0].lingue, undefined, "le traduzioni non escono nella risposta");
  assert.ok(r.j.pagine[0].quando);

  // build future: ?lingua=
  r = await a.chiama("/api/diario?lingua=de");
  assert.equal(r.j.pagine[0].titolo, "Sture Wörter");

  // stesso indirizzo che gioca in spagnolo (eventi delle partite) → spagnolo
  const ip = { "cf-connecting-ip": "203.0.113.7" };
  await a.chiama("/api/fb/eventi", { corpo: [{ tipo: "apertura" }, { tipo: "partita", lingua: "es", enigma: "x" }], intestazioni: ip });
  await pausa();
  r = await a.chiama("/api/diario", { intestazioni: ip });
  assert.equal(r.j.pagine[0].titolo, "Palabras tercas");
  assert.equal(r.j.lingua, "es");
  const chiavi = [...(await a.R.ctx.storage.list({ prefix: "ipl:" })).keys()];
  assert.equal(chiavi.length, 1);
  assert.ok(!chiavi[0].includes("203.0.113.7"), "l'indirizzo non si salva");

  // poi scarica il motore francese (ha cambiato lingua) → francese
  await a.chiama("/api/motore/fr/vocabolario.txt", { intestazioni: ip });
  await pausa();
  assert.equal((await a.chiama("/api/diario", { intestazioni: ip })).j.lingua, "fr");

  // un altro indirizzo non è toccato; Accept-Language (web) e paese
  assert.equal((await a.chiama("/api/diario", { intestazioni: { "cf-connecting-ip": "198.51.100.1" } })).j.lingua, "it");
  assert.equal((await a.chiama("/api/diario", { intestazioni: { "accept-language": "pt-BR,pt;q=0.9" } })).j.pagine[0].titolo, "Palavras teimosas");
  assert.equal((await a.chiama("/api/diario", { intestazioni: { "cf-ipcountry": "US" } })).j.lingua, "en");

  // intestazioni interne finte dal telefono non passano
  assert.equal((await a.chiama("/api/diario", { intestazioni: { "x-diario-lingua": "de" } })).j.lingua, "it");
  // la rotta interna non si apre senza segreto
  await a.chiama("/api/diario-lingua-ip", { corpo: { chiave: "a".repeat(24), lingua: "de" } });
  assert.equal(await a.R.ctx.storage.get("ipl:" + "a".repeat(24)), undefined, "dall'esterno non arriva al server dei dati");
  assert.equal((await a.R.fetch(new Request("https://x/api/diario-lingua-ip", { method: "POST", body: JSON.stringify({ chiave: "a".repeat(24), lingua: "de" }) }))).status, 403);
});

test("diario lingue: lingua non ancora tradotta → italiano; pagina riscritta a mano → traduzioni rifatte", async () => {
  const a = crea({ AI: aiFinta() });
  await conPagine(a);
  assert.equal((await a.chiama("/api/diario?lingua=en")).j.pagine[0].testo, TESTO_IT);
  await a.R.traduciDiario(10);
  const nuovo = "Pagina nuova scritta a mano: questa settimana avete trovato tantissime parole e io vi ho seguito una per una.";
  assert.equal((await a.chiama("/api/diario?k=segreto-di-prova", { corpo: { testo: nuovo, titolo: "Nuova" } })).status, 200);
  const r = await a.chiama("/api/diario?lingua=en");
  const p = r.j.pagine.find((x) => x.titolo === "Nuova");
  assert.equal(p.testo, nuovo, "finché non è tradotta di nuovo resta in italiano");
});

test("diario lingue: impronte vecchie di 30 giorni cancellate", async () => {
  const a = crea();
  const st = a.R.ctx.storage;
  await st.put("ipl:" + "a".repeat(24), { l: "en", t: Date.now() - 31 * 86400000 });
  await st.put("ipl:" + "b".repeat(24), { l: "de", t: Date.now() });
  assert.equal(await pulisciImpronte(st), 1);
  assert.deepEqual([...(await st.list({ prefix: "ipl:" })).keys()], ["ipl:" + "b".repeat(24)]);
});
