import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { enigmi, inLingua, percorsi } from "../eco/percorsi.js";

const ids = percorsi.classica.slice(0, 5);
const parola = (i, l = "it") => inLingua(enigmi.get(ids[i]), l).parola;
async function stanza(t, variante, numero, lingue = [], insieme = false) {
  t.mock.timers.enable({ apis: ["Date"], now: Date.parse("2026-12-16T13:00:00Z") });
  const a = crea();
  const modo = variante === "intesa" ? "2v2" : "battaglia";
  const giocatori = [];
  for (let i = 0; i < numero; ++i) giocatori.push(await a.giocatore("orione" + i));
  let codice;
  async function chiama(i, azione, corpo = {}, atteso = 200) {
    const r = await a.chiama("/api/acc/stanza-" + azione, {
      token: giocatori[i].token, corpo: { codice, lingua: lingue[i] || "it", varianti: true, ...corpo },
    });
    assert.equal(r.status, atteso, JSON.stringify(r.j));
    return r.j.stanza;
  }
  const iniziale = await chiama(0, "crea", { modo, variante, enigmi: ids });
  codice = iniziale.codice;
  assert.equal(iniziale.variante, variante);
  if (numero > 1) await chiama(1, "entra", { varianti: false }, 409);
  // Posti e squadre seguono l'ordine d'ingresso: uno alla volta, così le prove sanno chi è chi.
  if (!insieme) for (let i = 1; i < numero; ++i) await chiama(i, "entra");
  else await Promise.all(giocatori.slice(1).map((_, i) => chiama(i + 1, "entra")));
  await chiama(0, "avvia");
  t.mock.timers.tick(3100);
  const stato = i => chiama(i, "stato");
  const mossa = (i, dati, atteso, round = 0) =>
    chiama(i, "mossa", { round, enigma: ids[round], ...dati }, atteso);
  return { a, stato, chiama, codice, mossa, giocatori };
}

test("Chi entra nello stesso momento trova posto, due per squadra", async t => {
  const { stato } = await stanza(t, "intesa", 4, [], true);
  const { giocatori } = await stato(0);
  assert.deepEqual(giocatori.map(g => g.nick).sort(), ["orione0", "orione1", "orione2", "orione3"]);
  assert.equal(giocatori.filter(g => g.squadra === "A").length, 2);
});

test("Intesa divide gli indizi, nasconde i tentativi e passa una sola parola già provata", async t => {
  const { stato, mossa, chiama, a, codice, giocatori } = await stanza(t, "intesa", 4, ["it", "it", "en"]);
  for (const i of [0, 1, 2, 3]) {
    const s = await stato(i);
    assert.deepEqual(s.intesa.indici, i < 2 ? [0, 2, 4] : [1, 3, 4]);
  }
  const passa = (p, atteso = 200) => mossa(0, { azione: "passa", parola: p }, atteso);
  await passa("bicchiere", 409);
  await mossa(0, { parola: "bicchiere", best: 99, risolta: true });
  const io = (await stato(0));
  assert.equal(io.intesa.finito, false);
  assert.equal(io.intesa.ultimo.best, 0); // nessun asset nel server finto
  assert.deepEqual(io.intesa.tentativi, ["bicchiere"]);
  await mossa(0, { parola: "ombrello" });
  const libera = await mossa(0, { parola: "zzmessaggiocasuale", best: 88 });
  assert.equal(libera.intesa.ultimo.condivisibile, false);
  assert.ok(!libera.intesa.tentativi.includes("zzmessaggiocasuale"));
  await passa("zzmessaggiocasuale", 409);
  await mossa(0, { parola: "due parole" });
  await passa("due parole", 409);
  await mossa(0, { parola: parola(0, "en") });
  await passa(parola(0, "en"), 409); // la risposta esatta per il destinatario
  const st = a.U.ctx.storage;
  await st.put("blk:" + giocatori[2].id, [giocatori[0].id]);
  await passa("bicchiere", 403);
  await st.delete("blk:" + giocatori[2].id);
  await Promise.all([passa("bicchiere"), passa("bicchiere")]);
  await passa("ombrello", 409);
  const compagno = await chiama(2, "entra");
  assert.equal(compagno.intesa.ricevuta, "bicchiere");
  assert.ok(!JSON.stringify(compagno).includes("ombrello"));
  for (const i of [1, 3]) assert.ok(!JSON.stringify(await stato(i)).includes("bicchiere"));
  assert.equal((await mossa(2, { parola: parola(0, "en") })).intesa.finito, true);
  for (const i of [0, 1, 3]) await mossa(i, { arreso: true });
  const successivo = await stato(2);
  assert.equal(successivo.round, 1);
  assert.equal(successivo.intesa.ricevuta, null);
  assert.equal(successivo.esiti[0].vince, "A");
  assert.ok(!JSON.stringify(await st.get("sa:" + codice)).includes("bicchiere"));
  t.mock.timers.tick(6100);
  await mossa(0, { parola: "bicchiere" });
  await mossa(0, { parola: "ombrello", enigma: ids[0] }, 200, 1);
  await chiama(0, "mossa", { parola: parola(1), risolta: true });
  const pulito = await stato(0);
  assert.equal(pulito.intesa.finito, false);
  assert.deepEqual(pulito.intesa.tentativi, []);
});

test("Bluff nasconde e blocca scelte e risposte, anche su reinvii o mosse concorrenti", async t => {
  const { stato, mossa, chiama } = await stanza(t, "bluff", 3);
  assert.equal((await stato(0)).bluff.fase, "scelta");
  const rischio = { azione: "rischia" };
  const indizio = { azione: "indizio" };
  const giusta = { azione: "finale", parola: parola(0) };
  await mossa(0, rischio);
  await mossa(0, rischio);
  await mossa(0, indizio, 409);
  await mossa(0, giusta, 409);
  const altre = (await stato(1));
  assert.deepEqual(altre.bluff.dichiarati, []);
  assert.equal(altre.bluff.scelta, null);
  assert.ok(!JSON.stringify(altre).includes("rischia"));
  await Promise.all([mossa(1, rischio), mossa(2, indizio)]);
  const rivelazione = await chiama(0, "entra");
  assert.deepEqual(rivelazione.bluff.dichiarati, ["orione0", "orione1"]);
  assert.equal(rivelazione.bluff.fase, "finale");
  await mossa(1, indizio, 409);
  await mossa(2, { risolta: true, parola: parola(0) }, 409);
  const s = await mossa(0, giusta);
  assert.equal(s.bluff.risolta, true);
  const tardi = await mossa(0, { azione: "finale", parola: "mare" });
  assert.equal(tardi.bluff.risolta, true);
  const vicini = await stato(1);
  assert.equal(vicini.giocatori[0].risolta, false);
  assert.equal(vicini.giocatori[0].best, 0);
  assert.ok(!JSON.stringify(vicini).includes(parola(0)));
  await mossa(1, { azione: "finale", parola: "mele", risolta: true, best: 100 });
  await mossa(1, giusta);
  const fine = await mossa(2, giusta);
  assert.equal(fine.round, 1);
  const puntiDi = Object.fromEntries(fine.giocatori.map(g => [g.nick ?? g.nome ?? g.id, g.punti]));
  assert.deepEqual([0, 1, 2].map(i => puntiDi["orione" + i]), [15, -5, 10]);
  assert.deepEqual(fine.esiti[0].righe.map(r => [r.scelta, r.risolta]), [["rischia", true], ["indizio", true], ["rischia", false]]);
  assert.deepEqual(fine.bluff.dichiarati, []);
  assert.equal(fine.bluff.scelta, null);
  await mossa(0, rischio, 200, 1); // prima del via
  t.mock.timers.tick(6100);
  await mossa(0, rischio); // dal round precedente
  assert.equal((await stato(0)).bluff.scelta, null);
});

test("Bluff a tempo scaduto assegna l'indizio, chi rischia non elude la penalità", async t => {
  const { stato, mossa } = await stanza(t, "bluff", 3);
  await mossa(0, { azione: "rischia" });
  t.mock.timers.tick(30000);
  assert.equal((await stato(1)).bluff.scelta, "indizio");
  await mossa(1, { azione: "rischia" }, 409);
  await mossa(1, { arreso: true });
  for (let i = 0; i < 3; i++) {
    t.mock.timers.tick(30500);
    // il server vero serve una lettura alla volta; il deposito finto no, e in parallelo può perdere un round
    for (const g of [0, 1, 2]) await stato(g);
  }
  const fine = await stato(0);
  assert.equal(fine.round, 1);
  assert.deepEqual(fine.giocatori.map(g => g.punti), [-5, 0, 0]);
});

test("Bluff completa cinque round con un solo premio e senza ritrasmettere parole", async t => {
  const { stato, mossa, a, giocatori } = await stanza(t, "bluff", 3);
  for (let round = 0; round < 5; round++) {
    if (round) t.mock.timers.tick(6200);
    for (const i of [0, 1, 2]) await mossa(i, { azione: i ? "indizio" : "rischia" }, 200, round);
    await Promise.all([0, 1, 2].map(i => mossa(i, { azione: "finale", parola: i === 2 ? "nessuno" : parola(round) }, 200, round)));
  }
  const s = await stato(2);
  assert.equal(s.finito, true);
  assert.equal(s.vince, "orione0");
  assert.deepEqual(s.ordine, ["orione0", "orione1", "orione2"]);
  assert.deepEqual(s.giocatori.map(g => g.punti), [75, 50, 0]);
  assert.equal(s.esiti.length, 5);
  assert.deepEqual(await stato(2), s);
  const premio = await a.U.ctx.storage.get("r:" + giocatori[0].id);
  assert.equal(premio.length, 1);
});

test("I compagni simulati partecipano all'Intesa", async t => {
  const { stato } = await stanza(t, "intesa", 1);
  t.mock.timers.tick(14000);
  const s = await stato(0);
  assert.ok(s.intesa.ricevuta);
  assert.notEqual(s.intesa.ricevuta, parola(0));
});

test("I simulati dichiarano e completano il Bluff senza tempi morti", async t => {
  const { mossa } = await stanza(t, "bluff", 1);
  const r = await mossa(0, { azione: "rischia" });
  assert.equal(r.bluff.fase, "finale");
  const fine = await mossa(0, { azione: "finale", parola: parola(0) });
  assert.equal(fine.round, 1);
  assert.equal(fine.esiti[0].righe.length, 3);
});

test("Le varianti rispettano modo, catalogo e finestre degli interruttori, senza disabilitare le stanze classiche", async () => {
  let regole = { "funzioni.intesa_2v2": { valore: false }, "funzioni.bluff_battaglia": { valore: false } };
  const a = crea({ ASPETTO: { idFromName: () => 1, get: () => ({ fetch: () => Response.json({ regole }) }) } });
  const g = await a.giocatore("creatore");
  const creaStanza = async (modo, variante, atteso, enigmi = ids) => {
    const r = await a.chiama("/api/acc/stanza-crea", { token: g.token, corpo: { modo, variante, enigmi } });
    assert.equal(r.status, atteso, JSON.stringify(r.j));
  };
  await creaStanza("battaglia", "intesa", 400);
  await creaStanza("2v2", "intesa", 400, [ids[0], ids[0], ids[1]]);
  await creaStanza("2v2", "intesa", 403);
  await creaStanza("battaglia", "bluff", 403);
  await creaStanza("2v2", undefined, 200);
  regole = { "funzioni.intesa_2v2": { valore: false, al: "2001-01-01" } };
  await creaStanza("2v2", "intesa", 200);
});
