// Temi delle feste automatici per la Home (dicembre 2026).
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea, storage } from "./ambiente.mjs";
import { Aspetto, cronTemi } from "../eco/aspetto.js";
import { POSTI, istanza, FESTE, mezzanotteRoma, occasioni, pasqua, temaDailyOccasione } from "../eco/temi_feste.js";
import { temaSettimana } from "../eco/tema_settimana.js";
import catalogo from "../eco/temi_feste_lingue.json" with { type: "json" };

const JPEG = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 4, 5, 6, 7, 8]);

test("aspetto: i nomi delle sette feste seguono la lingua richiesta", async () => {
  const chiavi = FESTE.map(({ id }) => id).sort();
  assert.equal(catalogo.version, 1);
  const nomiFeste = catalogo.lingue;
  assert.deepEqual(Object.keys(nomiFeste).sort(), ["de", "en", "es", "fr", "it", "pt"]);
  for (const nomi of Object.values(nomiFeste)) assert.deepEqual(Object.keys(nomi).sort(), chiavi);
  assert.deepEqual(nomiFeste.it, Object.fromEntries(FESTE.map(({ id, nome }) => [id, nome])));

  const st = storage();
  const d = new Aspetto({ storage: st }, {});
  const a = crea({ ASPETTO: { idFromName: () => 1, get: () => d } });
  const ora = Date.now();
  const dal = new Date(ora - 86400000).toISOString(), al = new Date(ora + 86400000).toISOString();
  const temi = Object.fromEntries(FESTE.map((f) => [f.id + "-2026", {
    festa: f.id, nome: f.nome, stato: "pronto", dal, al, priorita: f.priorita, immagini: {},
  }]));
  await st.put("manifesto", { temi });

  const base = await a.chiama("/api/aspetto");
  assert.equal(base.status, 200);
  assert.deepEqual(base.j.temi.map(({ nome }) => nome), FESTE.map(({ nome }) => nome));
  assert.equal(base.j.temi.length, 7);
  const attesi = {
    en: "Cosmic Christmas", es: "Navidad en el cosmos", fr: "Noël dans le cosmos",
    de: "Weihnachten im Kosmos", "pt-BR": "Natal no cosmos",
  };
  for (const [lingua, natale] of Object.entries(attesi)) {
    const risposta = await a.chiama("/api/aspetto?lingua=" + lingua);
    assert.equal(risposta.status, 200, lingua);
    assert.equal(risposta.j.temi.find(({ id }) => id === "natale-2026")?.nome, natale, lingua);
    assert.deepEqual(risposta.j.temi.map(({ nome, ...tema }) => tema), base.j.temi.map(({ nome, ...tema }) => tema));
    for (const [i, tema] of risposta.j.temi.entries()) {
      assert.ok(tema.nome.trim() && tema.nome !== base.j.temi[i].nome, lingua + " " + tema.id);
    }
  }
  for (const lingua of ["it", "xx"]) {
    assert.deepEqual((await a.chiama("/api/aspetto?lingua=" + lingua)).j, base.j, lingua);
  }
});

test("temi: calendario, Pasqua e mezzanotte di Roma", () => {
  assert.equal(pasqua(2027), "2027-03-28");
  assert.equal(pasqua(2026), "2026-04-05");
  assert.equal(mezzanotteRoma("2026-12-08"), "2026-12-07T23:00:00.000Z");
  assert.equal(mezzanotteRoma("2027-08-08"), "2027-08-07T22:00:00.000Z", "ora legale");
  const natale = istanza(FESTE.find((f) => f.id === "natale"), 2026);
  assert.equal(natale.id, "natale-2026");
  assert.equal(natale.fine, "2027-01-06");
  assert.equal(natale.al, "2027-01-06T23:00:00.000Z");
  const carnevale = istanza(FESTE.find((f) => f.id === "carnevale"), 2027);
  assert.equal(carnevale.fine, "2027-02-09", "martedì grasso");
  // il 31 dicembre ci sono sia Natale sia Capodanno (che vince per priorità nel gioco)
  assert.deepEqual(occasioni("2026-12-31").map((x) => x.id), ["natale-2026", "capodanno-2026"]);
  assert.deepEqual(occasioni("2026-12-12", 21).map((x) => x.id), ["natale-2026", "capodanno-2026"]);
  assert.deepEqual(occasioni("2026-12-06", 0), []);
});

test("temi: il Daily segue lo stesso calendario", () => {
  assert.equal(temaDailyOccasione("2026-12-20"), "natale");
  assert.equal(temaDailyOccasione("2027-01-03"), "natale");
  assert.equal(temaDailyOccasione("2027-01-15"), "inverno");
  assert.equal(temaDailyOccasione("2027-02-12"), "emozioni");
  assert.equal(temaDailyOccasione("2027-02-08"), "arte", "Carnevale");
  assert.equal(temaDailyOccasione("2026-10-30"), "miti");
  assert.equal(temaDailyOccasione("2027-07-10"), "mare");
  assert.equal(temaDailyOccasione("2027-03-10"), null);
  assert.equal(temaSettimana(new Date("2026-12-20T12:00:00Z")).id, "natale");
});

function ambiente({ scritte = 0, podSpento = false, dorme = false } = {}) {
  const pod = [];
  let conScritte = scritte;
  const D = new Aspetto({ storage: storage() }, {});
  const a = crea({
    ASPETTO: { idFromName: () => 1, get: () => ({ fetch: (r) => D.fetch(r) }) },
    AI: { run: async () => ({ response: conScritte-- > 0 ? "YES" : "NO" }) },
    AEHTRA_CHATPOD: { attuale: async () => (podSpento ? null : { id: "dziri4eaet9her", token: "tok", ultimoUso: dorme ? Date.now() - 3600000 : Date.now() - 60000 }) },
    FETCH_POD: async (url, opz) => {
      const corpo = JSON.parse(opz.body);
      pod.push(corpo);
      if (corpo.lavoro) return Response.json({ immagine: JPEG.toString("base64"), seme: 7, ms: 11000 });
      return Response.json({ lavoro: "abcdef123456", davanti: 0 }, { status: 202 });
    },
  });
  return { ...a, pod, D, env: a.env };
}

const prima = globalThis.fetch;
globalThis.fetch = async (url, o) => (String(url).startsWith("https://raw.githubusercontent.com/") ? new Response(new Uint8Array([0x52, 0x49, 0x46, 0x46])) : prima(url, o));

test("temi: il cron prepara Natale da solo, poi il gioco lo riceve nei giorni giusti", async () => {
  const a = ambiente();
  const ora = Date.parse("2026-12-06T22:00:00Z");
  const ad = await a.giocatore("capo", { admin: true });
  // ogni posto: un giro per mettere in coda, uno per ritirare l'immagine
  const esiti = [];
  for (let i = 0; i < POSTI.length * 2 + 1; i++) esiti.push((await cronTemi(a.env, ora, { tempo: 0 })).fatto);
  assert.equal(esiti.at(-1), "niente da fare");
  assert.equal(esiti.filter((x) => x === "immagine pronta").length, POSTI.length, "Natale: 5 immagini (Capodanno è a più di 3 settimane)");
  const scene = a.pod.filter((c) => c.base);
  assert.ok(scene.length >= 2 && scene.every((c) => c.forza === 0.78 && c.riscrivi === false));
  assert.ok(a.pod.every((c) => c.lavoro || /no text/.test(c.prompt)));
  // il 6 dicembre il gioco non ha ancora il tema in uso, ma lo scarica (inizia tra meno di 3 giorni)
  const m = (await a.chiama("/api/aspetto")).j;
  assert.deepEqual(m.temi.map((t) => t.id), ["natale-2026"], "Capodanno arriva più avanti");
  const natale = m.temi[0];
  {
    assert.equal(natale.effetto.tipo, "neve");
    assert.deepEqual(Object.keys(natale.immagini).sort(), [...POSTI].sort());
    // le immagini si scaricano
    const img = await a.chiama("/api/aspetto/img/" + natale.immagini.scena_osservatorio);
    assert.equal(img.status, 200);
  }
  // pannello admin: calendario con lo stato
  const cal = await a.chiama("/api/gestione/aspetto-temi", { token: ad.token });
  const voce = cal.j.temi.find((t) => t.id === "natale-2026");
  assert.equal(voce.stato, "pronto");
  // sospendi e riattiva
  let r = await a.chiama("/api/gestione/aspetto-tema-azione", { token: ad.token, corpo: { id: "natale-2026", azione: "sospendi" } });
  assert.equal(r.status, 200);
  const reg = (await a.chiama("/api/gestione/aspetto", { token: ad.token })).j;
  assert.match(reg.registro[0].azione, /natale-2026 sospeso/);
});

test("temi: con scritte nell'immagine si rifà, col pod spento si aspetta", async () => {
  const a = ambiente({ scritte: 1 });
  const ora = Date.parse("2026-12-06T22:00:00Z");
  await cronTemi(a.env, ora, { tempo: 0 });
  assert.equal((await cronTemi(a.env, ora, { tempo: 0 })).fatto, "scritte trovate, si rifà");
  await cronTemi(a.env, ora, { tempo: 0 });
  assert.equal((await cronTemi(a.env, ora, { tempo: 0 })).fatto, "immagine pronta");
  const spento = ambiente({ podSpento: true });
  assert.equal((await cronTemi(spento.env, ora, { tempo: 0 })).fatto, "pod non disponibile");
  // la A100 accesa ma senza nessuno che usa Mira da un'ora: non la si tiene sveglia per i temi
  const dorme = ambiente({ dorme: true });
  assert.equal((await cronTemi(dorme.env, ora, { tempo: 0 })).fatto, "pod non disponibile");
  assert.equal(dorme.pod.length, 0);
});

test("temi: in un giro solo si fanno più immagini (finché c'è tempo)", async () => {
  const a = ambiente();
  const esito = await cronTemi(a.env, Date.parse("2026-12-06T22:00:00Z"), { tempo: 60000, attesa: 1 });
  assert.equal(esito.fatto, "niente da fare");
  const m = (await a.chiama("/api/aspetto")).j;
  assert.equal(Object.keys(m.temi[0].immagini).length, POSTI.length);
});
