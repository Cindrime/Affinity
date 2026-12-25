// Imbuto dei nuovi giocatori e link di sfida (dicembre 2026).
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { PROVE_DAL, PROVE_AL } from "../eco/imbuto.js";
import worker from "../eco/worker_avventure.js";

const giornoRoma = (ms) => new Intl.DateTimeFormat("sv-SE", { timeZone: "Europe/Rome" }).format(new Date(ms));
// mezzogiorno di Roma di N giorni fa (ora UTC 11:00 basta per stare nello stesso giorno)
const giorniFa = (n) => new Date(Date.parse(giornoRoma(Date.now() - n * 86400000) + "T11:00:00Z")).toISOString();

async function pagina(a, percorso, intestazioni = {}) {
  const r = await worker.fetch(new Request("https://cindrime.eu" + percorso, { headers: intestazioni }), a.env, { waitUntil() {} });
  return { status: r.status, testo: await r.text(), r };
}
const pausa = () => new Promise((r) => setTimeout(r, 10));

test("il link di sfida rispetta le varianti regionali e le preferenze del browser", async () => {
  const a = crea();
  const varianti = [
    ["it-IT", "it"], ["en-GB", "en"], ["es-MX", "es"],
    ["fr-CA", "fr"], ["de-AT", "de"], ["pt-BR", "pt"],
  ];
  for (const [tag, lingua] of varianti) {
    const preferenzaDiversa = lingua === "de" ? "en" : "de";
    const esplicita = await pagina(a, "/e/x1?l=" + tag, { "accept-language": preferenzaDiversa });
    assert.equal(esplicita.status, 200);
    assert.match(esplicita.testo, new RegExp(`<html lang="${lingua}">`), tag);
    if (lingua === "pt") assert.match(esplicita.testo, /Um amigo desafia você/);
  }
  for (const [intestazione, lingua] of [
    ["es-MX;q=0,fr-CA;q=0.8", "fr"],
    ["ja-JP,pt-BR;q=0,fr;q=0.0", "en"],
    ["fr-CA;q=0.6,es-MX;q=0.8", "es"],
    ["fr-CA;q=0.8,es-MX;q=0.8", "fr"],
  ]) {
    const r = await pagina(a, "/e/x1", { "accept-language": intestazione });
    assert.equal(r.status, 200);
    assert.match(r.testo, new RegExp(`<html lang="${lingua}">`), intestazione);
  }
});

test("imbuto: installazione, prima partita, prima parola, giorno dopo e 7 giorni, solo conteggi", async () => {
  const a = crea();
  // dieci giorni fa, o quindici se cade nei giorni 15–18/12/2026 in cui i web di prova sono nascosti
  const d = [10, 15].find((n) => { const g = giornoRoma(Date.parse(giorniFa(n))); return g < PROVE_DAL || g > PROVE_AL; });
  const capo = await a.giocatore("capo", { admin: true });
  const manda = (eventi) => a.chiama("/api/fb/eventi", { corpo: eventi });
  // A: telefono nuovo (build nuova): avvio, partita persa, poi trovata; torna il giorno dopo e dopo 8 giorni
  await manda([{ tipo: "avvio", primo: true, dispositivo: "tel-aaaaaaaaaa", quando: giorniFa(d) }]);
  await manda([{ tipo: "partita", risolta: false, dispositivo: "tel-aaaaaaaaaa", quando: giorniFa(d) }, { tipo: "partita", risolta: true, dispositivo: "tel-aaaaaaaaaa", quando: giorniFa(d) }]);
  await manda([{ tipo: "avvio", primo: false, dispositivo: "tel-aaaaaaaaaa", quando: giorniFa(d - 1) }]);
  await manda([{ tipo: "partita", risolta: true, dispositivo: "tel-aaaaaaaaaa", quando: giorniFa(d - 8) }]);
  // B: aveva già l'app prima delle misure: non è un'installazione, e le sue partite non contano
  await manda([{ tipo: "avvio", primo: false, dispositivo: "tel-bbbbbbbbbb", quando: giorniFa(d) }, { tipo: "partita", risolta: true, dispositivo: "tel-bbbbbbbbbb", quando: giorniFa(d) }]);
  // C: dal browser, apre e basta
  await manda([{ tipo: "avvio", primo: true, dispositivo: "web-1-2", quando: giorniFa(d) }]);
  // D: build vecchia (niente «avvio»): conta dalla prima partita
  await manda([{ tipo: "partita", risolta: false, dispositivo: "tel-dddddddddd", quando: giorniFa(d) }]);

  const r = await a.chiama("/api/gestione/imbuto", { token: capo.token });
  assert.equal(r.status, 200);
  const g = r.j.righe.find((x) => x.giorno === giornoRoma(Date.parse(giorniFa(d))));
  assert.deepEqual({ inst: g.inst, web: g.web, gioc: g.gioc, trov: g.trov, g2: g.g2, g7: g.g7 }, { inst: 3, web: 1, gioc: 2, trov: 1, g2: 1, g7: 1 });
  // da dove arrivano: app e browser separati
  assert.deepEqual({ appInst: g.appInst, webGioc: g.webGioc, appGioc: g.appGioc }, { appInst: 2, webGioc: 0, appGioc: 2 });
  assert.equal(r.j.percentuali.g2, 33);
  assert.equal(r.j.percentuali.trov, 33);
  assert.equal(r.j.appStore, "https://apps.apple.com/app/id6844633164");

  // niente codici dei telefoni salvati in chiaro, e gli «avvio» non finiscono nel registro degli eventi
  const tutto = JSON.stringify([...a.R.ctx.storage.mem.entries()].filter(([k]) => k.startsWith("imb")));
  assert.ok(!tutto.includes("tel-aaaaaaaaaa") && !tutto.includes("web-1-2"));
  const registro = [...a.R.ctx.storage.mem.entries()].filter(([k]) => k.startsWith("e:")).map(([, v]) => v.tipo);
  assert.ok(registro.length > 0 && !registro.includes("avvio"));

  // solo gli admin
  const io = await a.giocatore("luna");
  assert.equal((await a.chiama("/api/gestione/imbuto", { token: io.token })).status, 403);
});

test("imbuto: al primo giro ricostruisce anche gli eventi già nel registro", async () => {
  const a = crea();
  const capo = await a.giocatore("capo", { admin: true });
  const st = a.R.ctx.storage;
  // eventi di prima del deploy (telefono: «quando» senza fuso, conta «ricevuto»)
  await st.put("e:000000001", { tipo: "partita", risolta: true, dispositivo: "tel-vecchio01", quando: "2026-01-01T10:00:00.000", ricevuto: giorniFa(5) });
  await st.put("e:000000002", { tipo: "partita", risolta: true, dispositivo: "tel-vecchio01", ricevuto: giorniFa(4) });
  await st.put("e:000000003", { tipo: "indizio_voto", dispositivo: "tel-vecchio02", ricevuto: giorniFa(4) });
  await st.put("eN", 3);
  const r = await a.chiama("/api/gestione/imbuto", { token: capo.token });
  const g5 = r.j.righe.find((x) => x.giorno === giornoRoma(Date.parse(giorniFa(5))));
  const g4 = r.j.righe.find((x) => x.giorno === giornoRoma(Date.parse(giorniFa(4))));
  assert.deepEqual([g5.inst, g5.trov, g5.g2], [1, 1, 1]);
  assert.deepEqual([g4.inst, g4.gioc], [1, 0]);
  assert.equal(await st.get("imbCur"), 3);
  // un secondo giro non conta due volte
  const r2 = await a.chiama("/api/gestione/imbuto", { token: capo.token });
  assert.equal(r2.j.totale.inst, 2);
});

test("link di sfida: lingua di chi lo apre, anteprima social, app, browser e App Store", async () => {
  const a = crea();
  const capo = await a.giocatore("capo", { admin: true });
  const de = await pagina(a, "/e/aehtra-42", { "accept-language": "de-DE,de;q=0.9,en;q=0.8", "user-agent": "Mozilla/5.0 (iPhone)" });
  assert.equal(de.status, 200);
  assert.match(de.testo, /<html lang="de">/);
  assert.match(de.testo, /In Allusive öffnen/);
  assert.match(de.testo, /property="og:title" content="Eine Herausforderung bei Allusive"/);
  assert.match(de.testo, /og:image" content="https:\/\/cindrime.eu\/anteprima-allusive\.png"/);
  assert.match(de.testo, /name="apple-itunes-app" content="app-id=6844633164, app-argument=https:\/\/cindrime.eu\/e\/aehtra-42"/);
  assert.match(de.testo, /href="affinity:\/\/enigma\/aehtra-42"/);
  assert.match(de.testo, /href="\/gioco\/\?e=aehtra-42"/);
  assert.match(de.testo, /href="https:\/\/apps.apple.com\/app\/id6844633164"/);
  assert.match(de.testo, /Als Gast spielen/);
  // ?l= vince sul browser; lingua non tra le 6 → inglese; nessuna lingua → italiano
  assert.match((await pagina(a, "/e/x1?l=pt", { "accept-language": "de" })).testo, /Abrir no Allusive/);
  assert.match((await pagina(a, "/e/x1", { "accept-language": "ja-JP,ja" })).testo, /Open in Allusive/);
  assert.match((await pagina(a, "/e/x1")).testo, /Apri in Allusive/);
  // codici strani ripuliti
  assert.ok(!(await pagina(a, "/e/%3Cscript%3E")).testo.includes("<script>a"));
  // anteprima di WhatsApp: conta come anteprima, non come visita
  await pagina(a, "/e/x1", { "user-agent": "WhatsApp/2.23.20 i" });
  await pausa();
  assert.equal((await a.chiama("/api/imbuto/link", { corpo: { cosa: "web" } })).status, 200);
  assert.equal((await a.chiama("/api/imbuto/link", { corpo: { cosa: "visite" } })).status, 400);
  const r = await a.chiama("/api/gestione/imbuto", { token: capo.token });
  assert.deepEqual(r.j.link.totale, { visite: 5, anteprime: 1, app: 0, web: 1, store: 0 });

  // l'admin nasconde il tasto App Store (vuoto) o lo cambia; link non Apple rifiutato
  assert.equal((await a.chiama("/api/gestione/imbuto", { token: capo.token, corpo: { appStore: "https://esempio.it" } })).status, 400);
  const via = await a.chiama("/api/gestione/imbuto", { token: capo.token, corpo: { appStore: "" } });
  assert.equal(via.j.appStore, "");
  const senza = (await pagina(a, "/e/x1")).testo;
  assert.ok(!senza.includes("apps.apple.com") && !senza.includes("apple-itunes-app"));
  const nuovo = await a.chiama("/api/gestione/imbuto", { token: capo.token, corpo: { appStore: "https://apps.apple.com/it/app/allusive/id6844633164" } });
  assert.equal(nuovo.j.appStore, "https://apps.apple.com/it/app/allusive/id6844633164");
  assert.match((await pagina(a, "/e/x1")).testo, /app-id=6844633164/);

  // file per i link universali di iOS
  const aasa = JSON.parse((await pagina(a, "/.well-known/apple-app-site-association")).testo);
  assert.deepEqual(aasa.applinks.details[0].appIDs, ["B3WZBQYVT9.com.affinityla.affinity"]);

  // pagina admin web: riquadro «Nuovi giocatori» e modulo del link App Store
  const adm = await pagina(a, "/api/admin?k=segreto-di-prova");
  assert.match(adm.testo, /Nuovi giocatori/);
  assert.match(adm.testo, /name=azione value=appstore/);
});

test("imbuto: prima partita guidata (vinta, svelata, saltata) e salvaserie", async () => {
  const a = crea();
  const capo = await a.giocatore("capo", { admin: true });
  const manda = (eventi) => a.chiama("/api/fb/eventi", { corpo: eventi });
  const q = giorniFa(3);
  await manda([{ tipo: "avvio", primo: true, dispositivo: "tel-intro0001", quando: q }, { tipo: "intro", esito: "vinta", tentativi: 4, aiuti: 1, dispositivo: "tel-intro0001", quando: q }]);
  await manda([{ tipo: "avvio", primo: true, dispositivo: "tel-intro0002", quando: q }, { tipo: "intro", esito: "vinta", tentativi: 6, aiuti: 2, dispositivo: "tel-intro0002", quando: q }]);
  await manda([{ tipo: "avvio", primo: true, dispositivo: "tel-intro0003", quando: q }, { tipo: "intro", esito: "svelata", tentativi: 9, aiuti: 5, dispositivo: "tel-intro0003", quando: q }]);
  // una seconda «intro» dallo stesso telefono (reinstallazione dei dati) non conta due volte
  await manda([{ tipo: "avvio", primo: true, dispositivo: "tel-intro0004", quando: q }, { tipo: "intro", esito: "saltata", dispositivo: "tel-intro0004", quando: q }, { tipo: "intro", esito: "vinta", tentativi: 1, dispositivo: "tel-intro0004", quando: q }]);
  // salvaserie: eventi per giorno, anche da chi aveva l'app da prima, e non fanno da installazione
  await manda([{ tipo: "serie", cosa: "scudo", serie: 12, dispositivo: "tel-vecchio99", quando: giorniFa(1) }, { tipo: "serie", cosa: "fermata", serie: 8, dispositivo: "tel-vecchio98", quando: giorniFa(1) }, { tipo: "serie", cosa: "ricucita", serie: 9, dispositivo: "tel-vecchio98", quando: giorniFa(1) }, { tipo: "serie", cosa: "boh", dispositivo: "tel-vecchio98", quando: giorniFa(1) }]);

  const r = await a.chiama("/api/gestione/imbuto", { token: capo.token });
  assert.equal(r.status, 200);
  assert.deepEqual({ v: r.j.intro.vinta, s: r.j.intro.svelata, x: r.j.intro.saltata, g: r.j.intro.giocate, pc: r.j.intro.vinte, m: r.j.intro.mediaTentativi, a: r.j.intro.aiuti }, { v: 2, s: 1, x: 1, g: 4, pc: 50, m: 5, a: 8 });
  assert.deepEqual(r.j.serie, { scudo: 1, fermata: 1, ricucita: 1 });
  assert.equal(r.j.totale.inst, 4);
  const g = r.j.righe.find((x) => x.giorno === giornoRoma(Date.parse(q)));
  assert.deepEqual([g.introV, g.introS, g.introX], [2, 1, 1]);
});

test("imbuto: impronte dei telefoni cancellate dopo 90 giorni senza attività (privacy)", async () => {
  const { storage } = await import("./ambiente.mjs");
  const { contaEventi, pulisciImpronte, recupera } = await import("../eco/imbuto.js");
  const st = storage();
  const adesso = Date.parse("2027-04-01T10:00:00Z");
  const giorno = (n) => new Date(adesso - n * 86400000).toISOString();
  await contaEventi(st, [{ tipo: "avvio", primo: true, dispositivo: "tel-vecchio01", quando: giorno(120) }], adesso);
  await contaEventi(st, [{ tipo: "avvio", primo: true, dispositivo: "tel-attivo001", quando: giorno(120) }], adesso);
  await contaEventi(st, [{ tipo: "partita", risolta: true, dispositivo: "tel-attivo001", quando: giorno(10) }], adesso);
  await st.put("imbv:senzadata", { c: "2026-12-01" }); // salvata prima della regola: il conto parte da oggi
  const prima = [...(await st.list({ prefix: "imbv:" })).values()];
  assert.equal(prima.length, 3);
  assert.equal(await pulisciImpronte(st, adesso), 1);
  const dopo = await st.list({ prefix: "imbv:" });
  assert.equal(dopo.size, 2);
  assert.equal(dopo.get("imbv:senzadata").u, "2027-04-01");
  assert.ok([...dopo.values()].every((r) => r.u >= "2027-01-01"));
  // i conteggi per giorno restano
  assert.ok((await st.list({ prefix: "imb:" })).size >= 1);
  // recupera la fa una volta al giorno
  await recupera(st, 10, adesso);
  assert.equal(await st.get("imbPulito"), "2027-04-01");
});

test("le prove automatiche (Chrome di test, localhost, «AllusiveProva») non entrano nell'imbuto", async () => {
  const a = crea();
  const capo = await a.giocatore("capo", { admin: true });
  const ev = (d) => [{ tipo: "avvio", primo: true, dispositivo: d, quando: giorniFa(20) }, { tipo: "partita", risolta: true, dispositivo: d, quando: giorniFa(20) }];
  const uaChrome = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) HeadlessChrome/140.0 Safari/537.36";
  for (const [d, intestazioni] of [
    ["web-1-1", { "user-agent": uaChrome }],
    ["web-2-2", { origin: "http://127.0.0.1:8788" }],
    ["web-3-3", { "user-agent": "Mozilla/5.0 Firefox/130 AllusiveProva" }],
  ]) {
    const r = await a.chiama("/api/fb/eventi", { corpo: ev(d), intestazioni });
    assert.equal(r.j.prova, true, d);
  }
  await a.chiama("/api/fb/eventi", { corpo: ev("web-4-4"), intestazioni: { "user-agent": "Mozilla/5.0 (iPhone) Safari/604.1" } });
  const r = await a.chiama("/api/gestione/imbuto", { token: capo.token });
  const g = r.j.righe.find((x) => x.giorno === giornoRoma(Date.parse(giorniFa(20))));
  assert.equal(g.inst, 1);
  assert.equal(g.web, 1);
});

test("i web del 15–18/12/2026 (prove nostre) non si mostrano, gli altri giorni sì", async () => {
  const a = crea();
  const { riepilogo } = await import("../eco/imbuto.js");
  const st = a.R.ctx.storage;
  await st.put("imb:2026-12-16", { app: { inst: 1, gioc: 1 }, web: { inst: 40, gioc: 0, introX: 40 } });
  await st.put("imb:2026-12-20", { app: { inst: 0 }, web: { inst: 2, gioc: 1 } });
  const r = await riepilogo(st, 30, Date.parse("2026-12-22T11:00:00Z"));
  const g16 = r.righe.find((x) => x.giorno === "2026-12-16"), g20 = r.righe.find((x) => x.giorno === "2026-12-20");
  assert.equal(g16.web, 0);
  assert.equal(g16.inst, 1);
  assert.equal(g16.introX, 0);
  assert.equal(g20.web, 2);
  assert.equal(r.totale.web, 2);
});
