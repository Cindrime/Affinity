// Grafica nuova dal server (13/12/2026): skin delle feste e copertine dipinte entrano da sole, una volta.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { crea, storage } from "./ambiente.mjs";
import { Aspetto } from "../eco/aspetto.js";
import { graficaServer, FESTE_SKIN } from "../eco/grafica_server.js";

function ambiente() {
  const D = new Aspetto({ storage: storage() }, {});
  const a = crea({ ASPETTO: { idFromName: () => 1, get: () => ({ fetch: (r, i) => D.fetch(typeof r === "string" ? new Request(r, i) : r) }) } });
  // file statici del sito: quelli veri della cartella contenuti/
  a.env.ASSETS = { fetch: async (r) => {
    try { return new Response(await readFile(new URL(".." + new URL(r.url).pathname, import.meta.url))); }
    catch (e) { return new Response("no", { status: 404 }); }
  } };
  return { ...a, D };
}
const manifesto = async (a) => (await a.D.fetch(new Request("https://x/manifesto"))).json();

test("grafica server: 15 skin pubblicate a giri da 5, copertine al posto di quelle di Mira, una volta sola", async () => {
  const a = ambiente();
  // un episodio del Corvo già caricato, con la copertina di Mira
  await a.R.ctx.storage.put("gc:0000007", { id: "caso-7", titolo: "La caduta del Corvo", stato: "nuovo", intro: "x", capitoli: [] });
  await a.D.fetch(new Request("https://x/caso-salva", { method: "POST", body: new Uint8Array([0xff, 0xd8, 0xff, 1, 2, 3]),
    headers: { "x-meta": encodeURIComponent(JSON.stringify({ chiave: "caso-7:copertina", tipo: "image/jpeg" })) } }));
  await a.D.fetch(new Request("https://x/casi-indice", { method: "POST", body: JSON.stringify({ fatte: { "caso-7:copertina": 1 }, lavori: {} }) }));

  let e = await graficaServer(a.env);
  assert.equal(e.copertine, 2, JSON.stringify(e));
  assert.equal(e.skin, 5);
  for (let i = 0; i < 3; i++) e = await graficaServer(a.env);
  assert.equal(e.skin, 0);
  const m = await manifesto(a);
  const skin = Object.values(m.premi).filter((x) => x.tipo === "skin");
  assert.equal(skin.length, 15);
  assert.ok(skin.every((x) => x.stato === "pubblicato" && x.pose.base && x.pose.parla && x.pose.posa2), JSON.stringify(skin[0]));
  const natale = m.premi.skin_nova_natale;
  assert.equal(natale.evento, true);
  assert.equal(natale.nome.de, "Nova · Weihnachten");
  assert.equal(m.premi.skin_loki_leggendaria.prezzo, FESTE_SKIN.leggendaria.prezzo);
  assert.equal(m.premi.skin_loki_leggendaria.evento, false);

  // copertina dipinta pubblica, quella di Mira resta come «prima»
  const indice = await (await a.D.fetch(new Request("https://x/casi-indice"))).json();
  assert.equal(indice.dipinte["caso-7:copertina"], "corvo_ep1");
  assert.ok(indice.prima["caso-7:copertina"]);
  const img = await a.D.fetch(new Request("https://x/caso/caso-7:copertina"));
  assert.ok((await img.arrayBuffer()).byteLength > 10000);

  // l'admin ritira una skin: il cron non la rimette
  await a.D.fetch(new Request("https://x/catalogo-stato", { method: "POST", body: JSON.stringify({ id: "skin_nova_natale", stato: "ritirato" }) }));
  await graficaServer(a.env);
  assert.equal((await manifesto(a)).premi.skin_nova_natale.stato, "ritirato");
});

test("grafica server: interruttore spento = non importa niente", async () => {
  const a = ambiente();
  await a.D.fetch(new Request("https://x/approva-regola", { method: "POST", body: JSON.stringify({ tipo: "regola", chiave: "funzioni.grafica_server", valore: false, chi: "prova" }) }));
  const e = await graficaServer(a.env);
  assert.equal(e.spento, true);
  assert.equal(Object.keys((await manifesto(a)).premi || {}).length, 0);
});
