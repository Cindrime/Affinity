import assert from "node:assert/strict";
import test from "node:test";
import * as M from "../eco/party_motore.js";

async function partita(parola = "luna", forme = ["luna", "lune"]) {
  const d = { tipo: "impostore", titolo: "Chi finge?", testo: "Via", presentaSecondi: 0 };
  const formati = { serate: [{ id: "prova", round: [d] }] };
  const ctx = { formati, ora: 1, rnd: () => 0,
    servizi: { enigma: async () => ({ id: "prova", parola, forme }) } };
  const s = M.nuovaStanza({ codice: "12345", formati, ora: 1 });
  for (const id of ["a", "b", "c"]) M.entra(s, { id, nome: id, chiave: id, ora: 1 });
  await M.avvia(s, ctx);
  assert.equal(s.round.dati.impostore, "a");
  return { s, ctx,
    scrivi: (id, testo) => M.azione(s, id, { testo }, ctx),
    vista: id => M.vista(s, s.giocatori.find(g => g.id === id), formati, ctx.ora).round,
  };
}

test("Impostore · una soluzione in una frase non sostituisce l’ultima associazione valida", async () => {
  const { scrivi, vista, s } = await partita();
  assert.ok((await scrivi("b", "lunatico")).ok);
  for (const testo of ["luna!", "LUNA", "la luna piena", "una LÙNA…", "due lune", "l’una e la luna", "lu\u200bna", "🌙ＬＵＮＡ"]) {
    assert.ok((await scrivi("b", testo)).errore, testo);
    assert.equal(vista("b").mia, "lunatico");
  }
  await scrivi("a", "mare");
  await scrivi("c", "notte");
  assert.equal(s.fase, "vota");
  assert.deepEqual(vista().associazioni.map(x => x.testo), ["mare", "lunatico", "notte"]);
});

test("Impostore · apostrofi, accenti e risposte composte", async () => {
  const { scrivi } = await partita("caffè", ["caffè", "caffè latte"]);
  assert.ok((await scrivi("b", "l’espresso al caffe")).errore);
  assert.ok((await scrivi("b", "caffettiera")).ok);
  const composta = await partita("ferro da stiro", []);
  assert.ok((await composta.scrivi("b", "un ferro-da-stiro!")).errore);
  assert.ok((await composta.scrivi("b", "ferro")).ok);
});

test("Impostore · nessuna conferma privata durante la scrittura, TV protetta e tentativo finale valido", async () => {
  const { s, ctx, scrivi, vista } = await partita();
  const ricevuta = await scrivi("a", "notte");
  assert.deepEqual(await scrivi("a", "luna!"), ricevuta);
  assert.equal(vista("a").mia, "luna!");
  assert.equal(vista("a").parola, undefined);
  assert.ok(vista().associazioni[0].fatto);
  await scrivi("b", "notte");
  await scrivi("c", "cratere");
  assert.equal(s.fase, "vota");
  for (const id of [undefined, "a", "b", "c"]) {
    assert.equal(vista(id).associazioni[0].testo, null);
  }
  assert.doesNotMatch(JSON.stringify(vista()), /luna/i);
  assert.doesNotMatch(JSON.stringify(vista("a")), /luna/i);
  for (const id of ["b", "c", "a"]) await M.azione(s, id, { voto: id === "a" ? "b" : "a" }, ctx);
  assert.equal(s.fase, "ultima");
  assert.equal(vista().parola, undefined);
  await scrivi("a", "Luna");
  assert.equal(s.fase, "svela");
  assert.equal(vista().parola, "luna");
  assert.equal(s.round.punti.a, 100);
});

test("Impostore · anche alla scadenza vengono oscurate risposte di una sessione precedente", async () => {
  const { s, ctx, vista } = await partita();
  s.round.dati.associazioni.b = "La luna piena!";
  await M.scaduto(s, { ...ctx, ora: s.scadenza });
  assert.equal(s.fase, "vota");
  assert.equal(vista().associazioni[1].testo, null);
});

test("Impostore · rientro su TV e telefono in una votazione avviata prima dell’aggiornamento", async () => {
  const { s, vista } = await partita();
  s.round.dati.associazioni = { a: "La luna!", b: "lunatico", c: "mare" };
  for (const fase of ["vota", "ultima"]) {
    s.fase = fase;
    assert.deepEqual(vista().associazioni.map(g => g.testo), [null, "lunatico", "mare"]);
    assert.equal(vista("a").mia, null);
    assert.equal(vista("b").mia, "lunatico");
  }
});
