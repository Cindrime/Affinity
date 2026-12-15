import test from "node:test";
import assert from "node:assert/strict";
import { Aspetto } from "../eco/aspetto.js";
import { crea, storage } from "./ambiente.mjs";
import worker from "../eco/worker_avventure.js";
import { INTERRUTTORI } from "../eco/interruttori.js";

test("il pannello riceve nomi e spiegazioni per ogni interruttore", t => {
  assert.ok(INTERRUTTORI.length);
  for (const campo of ["nome", "cosa"]) {
    const mancanti = INTERRUTTORI.filter(v => !v[campo]?.trim());
    assert.deepEqual(mancanti.map(v => v.id), [], campo);
  }
  for (const v of INTERRUTTORI) {
    const n = [...v.cosa.trim()].length;
    if (n > 140) t.diagnostic(v.id + " supera 140 caratteri (" + n + ")");
  }
});

test("la home admin collega le pagine HTML e le apre con la chiave di prova", async () => {
  const aspetto = new Aspetto({ storage: storage() }, {});
  const { env } = crea({ ASPETTO: { idFromName: () => 1, get: () => aspetto } });
  const apri = url => worker.fetch(new Request(url), env, { waitUntil() {} });
  env.ARCHIVIO = { idFromName: () => 1, get: () => ({ fetch: () => Response.json({ backup: [] }) }) };
  const home = new URL("https://affinity.test/api/admin");
  home.searchParams.set("k", env.AFFINITY_TOKEN);
  const risposta = await apri(home);
  assert.equal(risposta.status, 200);
  const html = await risposta.text();
  const link = new Map();
  for (const [, href] of html.matchAll(/<a\b[^>]*?\bhref=["']([^"']+)["']/gi)) {
    const url = new URL(href.replaceAll("&amp;", "&"), home);
    if (url.origin === home.origin && url.pathname.startsWith("/api/admin/")) {
      link.set(url.pathname.slice("/api/admin/".length), url);
    }
  }
  const pagine = [
    "accessi-admin",
    "annuncio",
    "archivio-partite",
    "badge",
    "bentornato",
    "bonus-orario",
    "cache/classifica",
    "cache/daily",
    "cache/eventi",
    "durata-sessioni",
    "enigma-consigliato",
    "errori",
    "eventi",
    "filtro-nick",
    "limite-amici",
    "limite-club",
    "limiti-scritture",
    "manutenzione",
    "modalita-settimana",
    "nuovi",
    "parola-settimana",
    "posta-programmata",
    "registro-regole",
    "ripristino-regole",
    "sfida-diretta",
    "silenzio",
    "stato",
    "tentativi-recupero",
    "velocita-rotte",
    "versione-minima",
  ];
  const problemi = [];
  for (const pagina of pagine) {
    if (!link.has(pagina)) { problemi.push(pagina + " assente"); continue; }
    const r = await apri(link.get(pagina));
    const tipo = ["accessi-admin", "errori", "registro-regole"].includes(pagina) ? "application/json" : "text/html";
    if (r.status !== 200 || !r.headers.get("content-type")?.startsWith(tipo)) {
      problemi.push(pagina + " HTTP " + r.status + " " + r.headers.get("content-type"));
    }
  }
  assert.deepEqual(problemi, []);
});
