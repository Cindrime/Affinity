import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import worker from "../eco/worker_avventure.js";

const attiva = { ALLUSIVE_CONDIVISIONE_ATTIVA: "1" };
const chiedi = (percorso, env = attiva, metodo = "GET") =>
  worker.fetch(new Request("https://allusive.test" + percorso, { method: metodo }), env);

test("condivisione: disattivata per impostazione predefinita", async () => {
  const r = await chiedi("/condividi/it/daily/3", {});
  assert.equal(r.status, 404);
});

test("condivisione: anteprime di Daily e vittoria nelle sei lingue", async () => {
  const lingue = [
    ["it", "it", "it_IT", "3 indizi"],
    ["en", "en", "en_US", "3 clues"],
    ["es", "es", "es_ES", "3 pistas"],
    ["fr", "fr", "fr_FR", "3 indices"],
    ["de", "de", "de_DE", "3 Hinweisen"],
    ["pt-br", "pt-BR", "pt_BR", "3 dicas"],
  ];
  const png = readFileSync(new URL("../icon-512.png", import.meta.url));
  assert.equal(png.toString("ascii", 12, 16), "IHDR");
  assert.equal(png.readUInt32BE(16), 512);
  assert.equal(png.readUInt32BE(20), 512);
  for (const [percorsoLingua, tag, locale, conteggio] of lingue) {
    const titoli = new Set();
    for (const modo of ["daily", "vittoria"]) {
      const percorso = `/condividi/${percorsoLingua}/${modo}/3`;
      const r = await chiedi(percorso + "?campagna=prova");
      assert.equal(r.status, 200);
      assert.match(r.headers.get("content-type"), /^text\/html/);
      const html = await r.text();
      assert(html.includes(`<html lang="${tag}">`));
      assert(html.includes(`<meta property="og:locale" content="${locale}">`));
      assert(html.includes(`<meta property="og:url" content="https://cindrime.eu${percorso}">`));
      assert(html.includes('<meta property="og:image" content="https://cindrime.eu/icon-512.png">'));
      assert(!html.includes("campagna=prova"));
      const titolo = html.match(/<meta property="og:title" content="([^"]+)">/)[1];
      const descrizione = html.match(/<meta property="og:description" content="([^"]+)">/)[1];
      assert(descrizione.includes(conteggio));
      if (modo === "daily") assert(titolo.includes("Daily") && descrizione.includes("Daily"));
      titoli.add(titolo);
    }
    assert.equal(titoli.size, 2);
  }
});

test("condivisione: gestisce un indizio, il numero assente e i metodi delle anteprime", async () => {
  const singolare = await chiedi("/condividi/pt-br/daily/1");
  assert((await singolare.text()).includes("com uma dica"));
  const generica = await chiedi("/condividi/en/vittoria");
  assert((await generica.text()).includes("I found the hidden word. Can you beat me?"));
  const testa = await chiedi("/condividi/en/daily/3", attiva, "HEAD");
  assert.equal(testa.status, 200);
  assert.equal(await testa.text(), "");
  const post = await chiedi("/condividi/en/daily/3", attiva, "POST");
  assert.equal(post.status, 405);
  assert.equal(post.headers.get("Allow"), "GET, HEAD");
  assert.equal((await chiedi("/condividi/zz/daily/3")).status, 404);
  assert.equal((await chiedi("/condividi/en/daily/6")).status, 404);
});

test("condivisione: il tasto App Store richiede l’indirizzo ufficiale configurato", async () => {
  const percorso = "/condividi/it/daily/3";
  for (const url of [undefined, "https://example.test/us/app/allusive/id123"]) {
    const r = await chiedi(percorso, { ...attiva, ALLUSIVE_APP_STORE_URL: url });
    const html = await r.text();
    assert.match(html, /<button class="azione" type="button" disabled>/);
    assert.doesNotMatch(html, /<a class="azione"/);
  }
  const url = "https://apps.apple.com/it/app/allusive/id123";
  const r = await chiedi(percorso, { ...attiva, ALLUSIVE_APP_STORE_URL: url });
  assert((await r.text()).includes(`<a class="azione" href="${url}">`));
});
