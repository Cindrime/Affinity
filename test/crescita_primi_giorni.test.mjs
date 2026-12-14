import assert from "node:assert/strict";
import { test } from "node:test";
import sequenza from "../eco/crescita_primi_giorni.v1.json" with { type: "json" };

const lingue = ["it", "en", "es", "fr", "de", "pt-BR"];

test("primi giorni: la sequenza parte spenta e non accumula inviti saltati", () => {
  assert.equal(sequenza.version, 1);
  assert.equal(sequenza.versione, sequenza.version);
  assert.deepEqual(sequenza.interruttore, { chiave: "crescita_primi_giorni", attivo: false });
  assert.deepEqual(sequenza.calendario, {
    fuso: "Europe/Rome",
    da: "creazione_account",
    recupera_giorni_saltati: false,
  });
  assert.deepEqual(
    sequenza.tappe.map(({ giorno, id, obiettivo }) => [giorno, id, obiettivo]),
    [
      [1, "prima_partita", "completa_una_partita_registrata"],
      [2, "prova_daily", "prova_il_daily_di_oggi"],
      [3, "sfida_amico", "sfida_un_amico"],
    ],
  );
});

test("primi giorni: il solo premio è una lettera senza monete", () => {
  const [primaPartita, daily, sfida] = sequenza.tappe;
  assert.deepEqual(primaPartita.premio, { tipo: "lettera_ricordo", monete: 0 });
  assert.equal(daily.premio, undefined);
  assert.equal(sfida.premio, undefined);
});

test("primi giorni: i messaggi sono completi nelle sei lingue e il nome Daily è costante", () => {
  for (const { giorno, id, testi } of sequenza.tappe) {
    assert.deepEqual(Object.keys(testi).sort(), [...lingue].sort(), id);
    for (const lingua of lingue) {
      const testo = testi[lingua];
      const campi = giorno === 1 ? ["invito", "premio"] : ["invito"];
      assert.deepEqual(Object.keys(testo).sort(), campi, id + " " + lingua);
      for (const campo of campi) {
        const valore = testo[campo];
        assert.equal(typeof valore, "string", id + " " + lingua + " " + campo);
        assert(valore.trim().length > 0, id + " " + lingua + " " + campo);
        if (lingua !== "it") assert.notEqual(valore, testi.it[campo], id + " " + lingua);
      }
      if (giorno === 2) assert.match(testo.invito, /\bDaily\b/, lingua);
    }
  }
});
