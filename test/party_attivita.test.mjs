import test from "node:test";
import assert from "node:assert/strict";
import * as M from "../eco/party_motore.js";

async function partita(tipo, spunto = "Una stella per {nome}", n = 3) {
  const d = { tipo, titolo: "Prova", testo: "Via", presentaSecondi: 0, secondi: 17, secondiVoto: 12, spunti: [spunto] };
  const formati = { serate: [{ id: "prova", round: [d] }] };
  const ctx = { formati, ora: 100, rnd: () => 0 };
  const s = M.nuovaStanza({ codice: "12345", ora: ctx.ora, formati });
  for (let i = 0; i < n; i++) M.entra(s, { id: String(i), chiave: "x", nome: "Sole" + i, ora: ctx.ora });
  await M.avvia(s, ctx);
  const scade = () => { ctx.ora = s.scadenza; return M.scaduto(s, ctx); };
  const invia = (i, a) => M.azione(s, String(i), a, ctx);
  const vista = i => M.vista(s, s.giocatori[i], formati, ctx.ora).round;
  const punti = () => s.giocatori.map(g => g.punti);
  return { s, scade, invia, vista, punti };
}

test("Chi di noi protegge il voto, consente ripensamenti e rifiuta il voto a sé", async () => {
  assert.equal((await partita("chi_di_noi", "Chi?", 2)).s.fase, "fine");
  const { invia, vista, punti } = await partita("chi_di_noi", "Chi?");
  assert.ok((await invia(0, { voto: "0" })).errore);
  assert.ok((await invia(0, { voto: "8" })).errore);
  await invia(0, { voto: "2" });
  await invia(0, { voto: "1" });
  assert.equal(vista(0).mioVoto, "1");
  assert.equal(vista(1).mioVoto, null);
  assert.equal(vista().voti, undefined);
  await invia(1, { voto: "2" });
  await invia(2, { voto: "1" });
  assert.deepEqual(vista().voti[0], { id: "1", voti: 2 });
  assert.deepEqual(punti(), [0, 50, 25]);
  assert.ok((await invia(2, { voto: "0" })).errore);
});

test("Il processo ammette solo la difesa dell’imputato e il verdetto della giuria", async () => {
  const { s, invia, vista, punti } = await partita("processo");
  assert.equal(vista().spunto, "Una stella per Sole0");
  assert.ok((await invia(2, { testo: "Falso!" })).errore);
  await invia(0, { testo: "Ero <altrove>" });
  assert.equal(s.fase, "vota");
  assert.equal(s.scadenza, 12100);
  assert.equal(vista().difesa, "Ero altrove");
  assert.ok((await invia(0, { scelta: 0 })).errore);
  assert.ok((await invia(1, { scelta: -1 })).errore);
  await invia(1, { scelta: 0 });
  assert.equal(vista().conteggi, undefined);
  await invia(2, { scelta: 1 });
  assert.deepEqual(vista().conteggi, [1, 1]);
  assert.deepEqual(punti(), [50, 25, 25]);
});

test("In Non ridere l’attore non vota e l’astensione non vale una risata", async () => {
  const { scade, invia, vista, punti } = await partita("non_ridere");
  assert.ok((await invia(0, { scelta: 0 })).errore);
  await invia(1, { scelta: 1 });
  assert.equal(vista(2).scelta, null);
  await scade();
  assert.deepEqual(vista().conteggi, [0, 1]);
  assert.deepEqual(punti(), [0, 25, 0]);
});

test("Il segreto del mimo resta sul telefono giusto, senza mostrare gli errori degli altri", async () => {
  const { invia, vista, punti } = await partita("mimo", "Caffè");
  assert.equal(vista(0).spunto, "Caffè");
  assert.ok((await invia(0, { testo: "Caffè" })).errore);
  await invia(1, { testo: "Biscotto" });
  assert.equal(vista(1).mia, "Biscotto");
  await invia(1, { testo: "il CAFFE" });
  for (const v of [vista(), vista(2)]) assert.doesNotMatch(JSON.stringify(v), /caff|biscotto/i);
  assert.ok((await invia(1, { testo: "Latte" })).errore);
  await invia(2, { testo: "Caffè" });
  assert.equal(vista().spunto, "Caffè");
  assert.deepEqual(punti(), [100, 100, 100]);
});

test("Intesa confronta solo allo svelamento e mantiene private le previsioni", async () => {
  const { invia, vista, punti } = await partita("intesa");
  await invia(0, { testo: "L’acqua" });
  await invia(1, { testo: "Acqua" });
  assert.doesNotMatch(JSON.stringify(vista(2)), /acqua/i);
  await invia(2, { testo: "Vento" });
  assert.deepEqual(vista().risposte.map(x => x.giusta), [true, true, false]);
  assert.deepEqual(punti(), [50, 100, 0]);
});

test("Storia passa la penna anche dopo timeout e uscita di un partecipante", async () => {
  const { s, scade, invia, vista, punti } = await partita("storia", "C’era una volta", 4);
  assert.ok((await invia(1, { testo: "Prima io" })).errore);
  await invia(0, { testo: "Una rana" });
  assert.equal(vista().turno, 1);
  M.esci(s, "2");
  await scade();
  assert.equal(vista().protagonista, "3");
  await invia(3, { testo: "felice." });
  assert.equal(s.fase, "svela");
  assert.deepEqual(vista().risposte.map(r => r.testo), ["Una rana", "felice."]);
  assert.deepEqual(punti(), [30, 0, 0, 30]);
});

test("I sei round arrivano al podio anche con dieci giocatori inattivi", async () => {
  for (const tipo of ["storia", "processo", "chi_di_noi", "non_ridere", "intesa", "mimo"]) {
    const { s, scade, punti } = await partita(tipo, "Luna", 10);
    assert.equal(s.fase, "gioco");
    for (let i = 0; i < 13 && s.fase !== "fine"; i++) await scade();
    assert.equal(s.fase, "fine", tipo);
    assert.deepEqual(punti(), Array(10).fill(0));
  }
});
