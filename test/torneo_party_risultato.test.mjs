import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("risultato Party privato: soltanto organizzatore e iscritti vedono le tre fasi", async () => {
  const a = crea();
  const [creatore, iscritto, esterno] = await Promise.all([
    a.giocatore("organizzatore"),
    a.giocatore("partecipante"),
    a.giocatore("esterno"),
  ]);

  const creato = new Date(a.orologio.ora).toISOString();
  const torneo = {
    id: "partyprova",
    formato: "punteggio",
    visibilita: "party",
    capienza: 4,
    codice: "ABC123",
    stato: "iscrizioni",
    creatore: creatore.id,
    creatoreNick: creatore.nick,
    iscritti: [creatore, iscritto].map(({ id, nick }) => ({ id, nick })),
    creato,
    iscrizioniFino: new Date(a.orologio.ora + 3_600_000).toISOString(),
    quota: 0,
    costo: 0,
    escrow: 0,
    montepremiMassimo: 0,
    premiPrevisti: [],
    enigmi: [],
  };
  const risultato = { classifica: [{ nick: iscritto.nick, posizione: 1 }], montepremi: 0, quando: creato };
  const annullato = { quando: creato, motivo: "annullato nella prova", da: "creatore" };
  const chiedi = (token, lingua) => a.chiama("/api/acc/torneo-risultato", {
    token, corpo: { id: torneo.id, lingua },
  });

  assert.equal((await chiedi(undefined, "en")).status, 401);
  const senzaId = await a.chiama("/api/acc/torneo-risultato", {
    token: iscritto.token, corpo: { id: "", lingua: "pt" },
  });
  assert.equal(senzaId.status, 404);
  assert.deepEqual(Object.keys(senzaId.j), ["errore"]);
  for (const fase of [
    { stato: "iscrizioni" },
    { stato: "concluso", risultato },
    { stato: "annullato", annullato },
  ]) {
    await a.U.ctx.storage.put("tr:" + torneo.id, { ...torneo, ...fase });

    const negato = await chiedi(esterno.token, "pt");
    assert.equal(negato.status, 403, fase.stato);
    assert.deepEqual(Object.keys(negato.j), ["errore"]);
    assert.equal(typeof negato.j.errore, "string");

    for (const [giocatore, lingua] of [[creatore, "en"], [iscritto, "pt"]]) {
      const risposta = await chiedi(giocatore.token, lingua);
      assert.equal(risposta.status, 200, fase.stato);
      assert.equal(risposta.j.stato, fase.stato);
      assert.equal(risposta.j.torneo.id, torneo.id);
      assert.equal(risposta.j.torneo.creatoreIo, giocatore === creatore);
      assert.equal(risposta.j.concluso, fase.stato !== "iscrizioni");
      if (risposta.j.concluso) {
        assert.deepEqual(risposta.j.risultato, fase.risultato ?? null);
        assert.deepEqual(risposta.j.annullato, fase.annullato ?? null);
      } else {
        assert.equal(risposta.j.risultato, undefined);
      }
    }
  }
});
