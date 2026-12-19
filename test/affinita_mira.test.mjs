import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { gunzipSync } from "node:zlib";
import { miraHttp, percentualeConMira, applica, LINGUE_MIRA, fileMira, righeEnigmaMira, valoreMira, testaMira, PARTI_MIRA } from "../eco/affinita_mira.js";

// Punteggi di Mira uguali in tutte le 6 lingue (eco/affinita_mira.js, data/affinita/mira-<lingua>.json.gz)
const root = new URL("../", import.meta.url);
const leggi = async (l) => JSON.parse(gunzipSync(await readFile(new URL(`data/affinita/mira-${l}.json.gz`, root))));
// origine (da quale parola italiana viene ogni punteggio): file a parte, solo per le prove
const origine = async (l) => JSON.parse(gunzipSync(await readFile(new URL(`data/affinita/mira-${l}.origine.json.gz`, root)))).origine;
const assets = { fetch: async (req) => { try { return new Response(await readFile(new URL(new URL(req.url).pathname.slice(1), root))); } catch { return new Response(null, { status: 404 }); } } };
const aspetto = (valore) => ({ idFromName: () => "aspetto", get: () => ({ fetch: async () => Response.json({ regole: valore == null ? {} : { "funzioni.affinita_mira": { valore } } }) }) });
const chiedi = (env, p) => miraHttp(new Request("https://cindrime.eu" + p), env, p);

test("Affinità di Mira: stessa coppia, stesso numero in tutte le lingue", async () => {
  const it = await leggi("it");
  let n = 0;
  for (const l of LINGUE_MIRA.slice(1)) {
    const f = await leggi(l);
    f.origine = await origine(l);
    assert.equal(f.versione, it.versione);
    assert.equal(f.tetto, it.tetto);
    for (const [id, parole] of Object.entries(f.soluzioni)) {
      for (const [w, v] of Object.entries(parole)) {
        if (f.origine[id][w] === '') continue; // giudizio diretto di Mira nella lingua (nessuna parola italiana d'origine)
        assert.equal(v, it.soluzioni[id][f.origine[id][w]], `${l} ${id} ${w}`);
        n++;
      }
    }
  }
  assert.ok(n > 0);
});

test("Affinità di Mira: manifesto e file uguali per tutte le lingue, interruttore unico", async () => {
  const acceso = { ASSETS: assets, ASPETTO: aspetto(null) }, spento = { ASSETS: assets, ASPETTO: aspetto(false) };
  const ja = await (await chiedi(acceso, "/api/affinita/mira")).json();
  assert.equal(ja.acceso, true);
  assert.deepEqual(ja.lingue, LINGUE_MIRA);
  for (const l of LINGUE_MIRA) {
    const r = await chiedi(acceso, "/api/affinita/mira/" + l);
    assert.equal(r.status, 200);
    assert.equal(r.headers.get("content-encoding"), "gzip"); // passa compresso, il Worker non lo legge
    const j = JSON.parse(gunzipSync(Buffer.from(await r.arrayBuffer())));
    assert.equal(j.versione, ja.versione); assert.equal(j.lingua, l);
    assert.equal((await chiedi(spento, "/api/affinita/mira/" + l)).status, 404);
  }
  const js = await (await chiedi(spento, "/api/affinita/mira")).json();
  assert.equal(js.acceso, false);
  assert.equal((await chiedi(acceso, "/api/affinita/mira/xx")).status, 404);
  // se manca anche una sola lingua non si accende nessuna (niente lingue privilegiate)
  const senzaDe = { ASSETS: { fetch: (req) => new URL(req.url).pathname.endsWith("mira-srv/de/testa.json") ? new Response(null, { status: 404 }) : assets.fetch(req) }, ASPETTO: aspetto(null) };
  assert.equal((await (await chiedi(senzaDe, "/api/affinita/mira")).json()).acceso, false);
});

test("Affinità di Mira: tornei con la stessa regola dell'app in ogni lingua", async () => {
  const acceso = { ASSETS: assets, ASPETTO: aspetto(null) }, spento = { ASSETS: assets, ASPETTO: aspetto(false) };
  const it = await fileMira(acceso, "it"), de = await fileMira(acceso, "de");
  de.origine = await origine("de");
  const id = Object.keys(de.soluzioni).find((x) => Object.keys(de.soluzioni[x]).length);
  const [w, v] = Object.entries(de.soluzioni[id]).find(([x]) => de.origine[id][x]);
  const italiana = de.origine[id][w];
  assert.equal(await percentualeConMira(acceso, "de", id, w, 3), v / 100);
  assert.equal(await percentualeConMira(acceso, "it", id, italiana, 3), v / 100);
  assert.equal(await percentualeConMira(spento, "de", id, w, 3), 3);
  // 14/12/2026: in tutte le lingue il vecchio motore non vale più per le parole che Mira non ha giudicato
  assert.equal(applica(de, id, "zzz-non-giudicata", 95), 0);
  assert.equal(applica(it, id, "zzz-non-giudicata", 95), 0);
  assert.equal(applica(it, "enigma-senza-punteggi", "x", 95), 95);
});

test("Affinità di Mira: parole nuove (rucola) valgono come l'equivalente se Mira non le ha giudicate", async () => {
  const { equivalenteMira } = await import("../eco/affinita_mira.js");
  const p = { soluzioni: { e1: { zzrucola: 4321 } }, nuove: { zzrucola: "insalata" }, scala: 1, tetto: 30 };
  assert.equal(equivalenteMira(p, "e1", "zzrucola"), null); // giudicata: punteggio di Mira
  assert.equal(applica(p, "e1", "zzrucola", null), 43.21);
  assert.equal(equivalenteMira(p, "e2", "zzrucola"), "insalata"); // non giudicata: come «insalata»
  assert.equal(equivalenteMira(p, "e2", "cane"), null); // parola del vocabolario: nessun cambio
  assert.equal(equivalenteMira(null, "e2", "zzrucola"), null); // interruttore spento
});

test("Affinità di Mira: partita classica dei registrati (taratura privata) con i numeri di Mira", async () => {
  const { valutaIpotesi } = await import("../eco/utenti.js");
  const { enigmi } = await import("../eco/percorsi.js");
  const acceso = { ASSETS: assets, ASPETTO: aspetto(null) }, spento = { ASSETS: assets, ASPETTO: aspetto(false) };
  const it = await fileMira(acceso, "it");
  const e = [...enigmi.values()].find((x) => x.parola === "cipolla" && it.soluzioni[x.id]);
  assert.ok(e, "enigma cipolla nel catalogo del server");
  const aglio = await valutaIpotesi(acceso, e, "aglio");
  assert.equal(aglio.punteggio, it.soluzioni[e.id].aglio / 100); // 92, non il 28% del motore di base
  assert.equal(aglio.esatta, false);
  assert.ok((await valutaIpotesi(spento, e, "aglio")).punteggio < 50); // interruttore spento: motore di prima
  assert.deepEqual(await valutaIpotesi(acceso, e, "cipolla"), { punteggio: 100, esatta: true });
  // parola che Mira non ha giudicato: niente vecchio motore (0%) e va nella coda «da giudicare»
  // (19/12: «trattore» ora è giudicata 25 dal secondo giro «più parole»: si prova con una parola mai giudicata)
  const t = await valutaIpotesi(acceso, e, "astronave");
  assert.equal(t.punteggio, 0); assert.equal(t.daGiudicare, "astronave");
  const { segnaDaGiudicare } = await import("../eco/utenti.js");
  const m = new Map(), st = { get: async (k) => m.get(k), put: async (k, v) => m.set(k, v) };
  await segnaDaGiudicare(st, e.id, "trattore", Date.now()); await segnaDaGiudicare(st, e.id, "trattore", Date.now());
  assert.equal(m.get("mdg:" + e.id + "\ttrattore").n, 2);
});

test("Affinità di Mira: i pezzi del server hanno gli stessi numeri del file dell'app, in tutte le lingue", async () => {
  const env = { ASSETS: assets };
  for (const l of LINGUE_MIRA) {
    const f = await leggi(l), t = await testaMira(env, l);
    assert.equal(t.versione, f.versione); assert.equal(t.parti, PARTI_MIRA); assert.deepEqual(t.nuove, f.nuove);
    for (const [id, parole] of Object.entries(f.soluzioni)) {
      const righe = await righeEnigmaMira(env, l, id);
      assert.equal(typeof righe, "string", `${l} ${id}`);
      for (const [w, v] of Object.entries(parole)) assert.equal(valoreMira(righe, w), v, `${l} ${id} ${w}`);
      assert.equal(valoreMira(righe, "zzz-non-giudicata"), undefined);
    }
    assert.equal(await righeEnigmaMira(env, l, "enigma-senza-punteggi"), null);
  }
});

test("Legami dal server: un enigma, tutti i legami (anche quelli che il file del telefono non ha), con interruttore", async () => {
  const regole = (r) => ({ idFromName: () => "aspetto", get: () => ({ fetch: async () => Response.json({ regole: r }) }) });
  const acceso = { ASSETS: assets, ASPETTO: regole({}) };
  const f = await leggi("it"), id = Object.keys(f.soluzioni).find((k) => Object.keys(f.soluzioni[k]).length > 5);
  const r = await chiedi(acceso, "/api/affinita/mira/it/enigma/" + encodeURIComponent(id));
  assert.equal(r.status, 200);
  const j = await r.json();
  assert.equal(j.formato, 1); assert.equal(j.versione, f.versione); assert.equal(j.id, id); assert.equal(j.lingua, "it");
  for (const [w, v] of Object.entries(f.soluzioni[id])) assert.equal(valoreMira(j.righe, w), v, w);
  const senza = await (await chiedi(acceso, "/api/affinita/mira/it/enigma/enigma-senza-punteggi")).json();
  assert.equal(senza.righe, null);
  // spento l'interruttore «Legami di affinità dal server» o quello di Mira: 404, l'app usa il file scaricato
  for (const off of [{ "funzioni.affinita_dal_server": { valore: false } }, { "funzioni.affinita_mira": { valore: false } }]) {
    assert.equal((await chiedi({ ASSETS: assets, ASPETTO: regole(off) }, "/api/affinita/mira/it/enigma/" + encodeURIComponent(id))).status, 404);
  }
  assert.equal((await chiedi(acceso, "/api/affinita/mira/xx/enigma/" + encodeURIComponent(id))).status, 404);
  // i pezzi del server hanno più legami del file dell'app (quelli deboli, sotto il 20%)
  let piu = 0;
  for (const k of Object.keys(f.soluzioni).slice(0, 200)) {
    const righe = await righeEnigmaMira({ ASSETS: assets }, "it", k);
    if (righe && righe.split("\n").length - 1 > Object.keys(f.soluzioni[k]).length) piu++;
  }
  assert.ok(piu > 0, "nessun legame in più sul server");
});
