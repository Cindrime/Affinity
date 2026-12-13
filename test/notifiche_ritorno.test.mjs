import assert from "node:assert/strict";
import { test } from "node:test";
import { scegliNotificaRitorno } from "../eco/notifiche_ritorno.js";

const base = {
  attivo: true,
  consenso: true,
  registroCompleto: true,
  lingua: "it",
  fuso: "Europe/Rome",
  adesso: Date.parse("2026-12-13T18:00:00Z"),
  segnali: { dailyDaFare: true },
};

test("ritorno: richiede attivazione, consenso, fuso e registro verificati", () => {
  assert.equal(scegliNotificaRitorno(), null);
  for (const dati of [
    { attivo: undefined }, { consenso: undefined }, { consenso: false },
    { registroCompleto: false }, { fuso: undefined }, { fuso: "fuso-ignoto" },
    { adesso: NaN }, { lingua: "zz" }, { ultimoGiorno: "ignoto" },
  ]) {
    assert.equal(scegliNotificaRitorno({ ...base, ...dati }), null, JSON.stringify(dati));
  }
});

test("ritorno: ammette le 08:00 ma non le 22:00 del giocatore", () => {
  const seleziona = (ora, fuso) => scegliNotificaRitorno({ ...base, adesso: Date.parse(ora), fuso });
  assert.equal(seleziona("2026-12-13T06:59:00Z", "Europe/Rome"), null);
  assert.equal(seleziona("2026-12-13T07:00:00Z", "Europe/Rome").giorno, "2026-12-13");
  assert(seleziona("2026-12-13T20:59:00Z", "Europe/Rome"));
  assert.equal(seleziona("2026-12-13T21:00:00Z", "Europe/Rome"), null);
  assert.equal(seleziona("2026-12-14T00:15:00Z", "America/Sao_Paulo").giorno, "2026-12-13");
  assert.equal(seleziona("2026-12-14T00:15:00Z", "Europe/Rome"), null);
  assert.equal(seleziona("2026-06-13T06:00:00Z", "Europe/Rome").giorno, "2026-06-13");
});

test("ritorno: rispetta un invio già registrato anche dopo un cambio di lingua o motivo", () => {
  const primo = scegliNotificaRitorno(base);
  assert.equal(primo.id, "daily-1");
  assert.equal(scegliNotificaRitorno({
    ...base, lingua: "pt-BR", ultimoGiorno: primo.giorno, segnali: { sfidaInAttesa: true },
  }), null);
  assert.equal(scegliNotificaRitorno({ ...base, ultimoGiorno: "2026-12-12" }).id, "daily-1");
});

test("ritorno: privilegia il torneo imminente e invita alla serie solo con Daily da fare", () => {
  const segnali = { torneoImminente: true, sfidaInAttesa: true, serieARischio: true, dailyDaFare: true };
  assert.equal(scegliNotificaRitorno({ ...base, segnali }).id, "torneo-1");
  assert.equal(scegliNotificaRitorno({ ...base, segnali: { ...segnali, torneoImminente: false } }).id, "sfida-1");
  assert.equal(scegliNotificaRitorno({ ...base, segnali: { serieARischio: true, dailyDaFare: true } }).id, "serie-1");
  assert.equal(scegliNotificaRitorno({ ...base, segnali: { serieARischio: true } }), null);
});

test("ritorno: ruota dodici testi distinti in ciascuna delle sei lingue", () => {
  const motivi = {
    torneo: { torneoImminente: true },
    sfida: { sfidaInAttesa: true },
    serie: { serieARischio: true, dailyDaFare: true },
    daily: { dailyDaFare: true },
  };
  const italiani = new Map();
  for (const lingua of ["it", "en", "es", "fr", "de", "pt-BR"]) {
    const tutti = new Set();
    for (const [motivo, segnali] of Object.entries(motivi)) {
      const scegli = invii => scegliNotificaRitorno({
        ...base, lingua, segnali, inviiPerMotivo: { [motivo]: invii },
      });
      for (const invii of [0, 1, 2]) {
        const r = scegli(invii);
        assert.equal(r.id, motivo + "-" + (invii + 1));
        assert(r.messaggio.trim().length > 0);
        if (lingua === "it") italiani.set(r.id, r.messaggio);
        else assert.notEqual(r.messaggio, italiani.get(r.id));
        if (motivo === "serie" || motivo === "daily") assert.match(r.messaggio, /\bDaily\b/);
        tutti.add(r.messaggio);
      }
      assert.deepEqual(scegli(3), scegli(0));
    }
    assert.equal(tutti.size, 12, lingua);
  }
  assert.deepEqual(scegliNotificaRitorno({ ...base, lingua: "pt" }), scegliNotificaRitorno({ ...base, lingua: "pt-BR" }));
});
