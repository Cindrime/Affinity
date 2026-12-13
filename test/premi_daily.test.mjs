import assert from "node:assert/strict";
import { test } from "node:test";
import { assegnaPremiDailyMensili } from "../eco/premi_daily.js";
import { storage } from "./ambiente.mjs";

const catalogo = {
  versione: 1,
  obiettivi: [4, 12, 24].map(soglia => ({
    id: "prova-daily-" + soglia, regola: "daily_mese", soglia, monete: 0,
  })),
};
const account = "account-prova";
const esito = (giorno, extra = {}) => ({ account, giorno, risolta: true, sospetto: "", ...extra });
const giorni = n => Array.from({ length: n }, (_, i) => esito(`2026-12-${String(i + 1).padStart(2, "0")}`));
const premi = assegnazioni => assegnazioni.map(a => a.regalo.oggetto);

test("premi Daily: spenti per impostazione predefinita e legati a un account", async () => {
  const st = storage();
  const dati = { account, giorno: "2026-12-24", esiti: giorni(24), catalogo };
  assert.deepEqual(await assegnaPremiDailyMensili(st, dati), []);
  assert.deepEqual(await assegnaPremiDailyMensili(st, { ...dati, attivo: true, account: "" }), []);
  assert.deepEqual(await assegnaPremiDailyMensili(st, { ...dati, attivo: true, esiti: null }), []);
  assert.equal(st.mem.size, 0);
});

test("premi Daily: contano solo date valide e uniche del mese per l'account", async () => {
  const st = storage();
  const dati = { attivo: true, account, giorno: "2026-12-15", catalogo };
  const esiti = [
    ...giorni(3),
    esito("2026-12-02"),
    esito("2026-11-30"),
    esito("2026-12-16"),
    esito("2026-12-04", { account: "altro-account" }),
    esito("2026-12-05", { risolta: false }),
    esito("2026-12-06", { sospetto: "da controllare" }),
    { giorno: "2026-12-07", chi: "@prova", risolta: true, sospetto: "" },
  ];
  assert.deepEqual(await assegnaPremiDailyMensili(st, { ...dati, esiti }), []);
  assert.deepEqual(premi(await assegnaPremiDailyMensili(st, { ...dati, esiti: [...esiti, esito("2026-12-08")] })), ["prova-daily-4"]);
  assert.deepEqual(await assegnaPremiDailyMensili(st, {
    ...dati, giorno: "2027-02-30", esiti: [
      esito("2027-02-01"), esito("2027-02-02"), esito("2027-02-03"), esito("2027-02-04"),
    ],
  }), []);
});

test("premi Daily: i tre traguardi vengono registrati una volta anche con invii paralleli", async () => {
  const st = storage();
  const dati = { attivo: true, account, giorno: "2026-12-24", catalogo, esiti: giorni(24) };
  const [prima, seconda] = await Promise.all([
    assegnaPremiDailyMensili(st, dati), assegnaPremiDailyMensili(st, dati),
  ]);
  assert.deepEqual(premi([...prima, ...seconda]), ["prova-daily-4", "prova-daily-12", "prova-daily-24"]);
  assert.equal((await st.list({ prefix: "premi-daily:" })).size, 3);
  assert.deepEqual(await assegnaPremiDailyMensili(st, {
    ...dati, giorno: "2027-01-04",
    esiti: ["01", "02", "03", "04"].map(n => esito("2027-01-" + n)),
  }), []);

  for (const premio of [...prima, ...seconda]) {
    assert.deepEqual(JSON.parse(JSON.stringify(premio.regalo)), {
      id: "premi-daily:" + account + ":" + premio.regalo.oggetto,
      oggetto: premio.regalo.oggetto,
      monete: 0,
    });
  }
  assert.equal((await st.list({ prefix: "mv:" })).size, 0);
  assert.equal((await st.list({ prefix: "r:" })).size, 0);
});
