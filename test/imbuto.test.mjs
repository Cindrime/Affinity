// Imbuto dei nuovi giocatori e link di sfida (dicembre 2026).
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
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
  const capo = await a.giocatore("capo", { admin: true });
  const manda = (eventi) => a.chiama("/api/fb/eventi", { corpo: eventi });
  // A: telefono nuovo (build nuova): avvio, partita persa, poi trovata; torna il giorno dopo e dopo 8 giorni
  await manda([{ tipo: "avvio", primo: true, dispositivo: "tel-aaaaaaaaaa", quando: giorniFa(10) }]);
  await manda([{ tipo: "partita", risolta: false, dispositivo: "tel-aaaaaaaaaa", quando: giorniFa(10) }, { tipo: "partita", risolta: true, dispositivo: "tel-aaaaaaaaaa", quando: giorniFa(10) }]);
  await manda([{ tipo: "avvio", primo: false, dispositivo: "tel-aaaaaaaaaa", quando: giorniFa(9) }]);
  await manda([{ tipo: "partita", risolta: true, dispositivo: "tel-aaaaaaaaaa", quando: giorniFa(2) }]);
  // B: aveva già l'app prima delle misure: non è un'installazione, e le sue partite non contano
  await manda([{ tipo: "avvio", primo: false, dispositivo: "tel-bbbbbbbbbb", quando: giorniFa(10) }, { tipo: "partita", risolta: true, dispositivo: "tel-bbbbbbbbbb", quando: giorniFa(10) }]);
  // C: dal browser, apre e basta
  await manda([{ tipo: "avvio", primo: true, dispositivo: "web-1-2", quando: giorniFa(10) }]);
  // D: build vecchia (niente «avvio»): conta dalla prima partita
  await manda([{ tipo: "partita", risolta: false, dispositivo: "tel-dddddddddd", quando: giorniFa(10) }]);

  const r = await a.chiama("/api/gestione/imbuto", { token: capo.token });
  assert.equal(r.status, 200);
  const g = r.j.righe.find((x) => x.giorno === giornoRoma(Date.parse(giorniFa(10))));
  assert.deepEqual({ inst: g.inst, web: g.web, gioc: g.gioc, trov: g.trov, g2: g.g2, g7: g.g7 }, { inst: 3, web: 1, gioc: 2, trov: 1, g2: 1, g7: 1 });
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
  assert.match(de.testo, /og:image" content="https:\/\/cindrime.eu\/icon-512.png"/);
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
