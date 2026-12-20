import test from "node:test";
import assert from "node:assert/strict";
import * as M from "../eco/party_motore.js";

async function partita() {
  const d = { tipo: "disegno", titolo: "Sotto le stelle", spunti: ["caffè"], presentaSecondi: 0 };
  const ctx = { ora: 500, rnd: () => 0, formati: { serate: [{ id: "arte", round: [d] }] } };
  const s = M.nuovaStanza({ codice: "12345", ...ctx });
  for (const id of ["Ada", "Bea", "Ciro"]) M.entra(s, { id, nome: id, ora: ctx.ora });
  await M.avvia(s, ctx);
  const vedi = i => M.vista(s, s.giocatori[i], ctx.formati, ctx.ora).round;
  const invia = (id, a) => M.azione(s, id, a, ctx);
  const penna = (t, rev = vedi(0).revisione) => invia("Ada", { scelta: s.scadenza + "/" + rev + "/" + t });
  return { s, ctx, vedi, invia, penna };
}

test("Disegno privato, tratti condivisi, risposte segrete e punti per chi disegna e indovina", async () => {
  const { s, vedi, penna, invia } = await partita();
  assert.equal(vedi(0).parola, "caffè");
  assert.ok((await invia("Ada", { testo: "caffè" })).errore);
  assert.ok((await invia("Bea", { scelta: s.scadenza + "/0/0ffff" })).errore);
  assert.ok((await penna("00000ffff")).ok);
  assert.deepEqual(vedi().tratti, ["00000ffff"]);
  assert.ok((await invia("Bea", { testo: "gatto" })).ok);
  assert.ok((await invia("Bea", { testo: " CAFFE\u0300 " })).esatta);
  assert.equal(s.fase, "gioco");
  for (const vista of [vedi(), vedi(2)]) {
    assert.equal(vista.parola, undefined);
    assert.ok(!JSON.stringify(vista).includes("gatto"));
  }
  assert.ok((await invia("Bea", { testo: "caffè" })).errore);
  assert.ok((await invia("Ciro", { testo: "caffè" })).esatta);
  assert.equal(s.fase, "svela");
  assert.equal(vedi().parola, "caffè");
  assert.deepEqual(s.giocatori.map(g => g.punti), [100, 100, 100]);
  assert.ok((await penna("-")).errore);
});

test("Tratti limitati, annullabili e protetti da ritrasmissioni e messaggi tardivi", async () => {
  const { s, ctx, vedi, penna } = await partita();
  for (const t of ["", "-", "3aaaa", "2xyza", "0aaa", "0" + "ffff".repeat(169)]) assert.ok((await penna(t)).errore);
  assert.ok((await penna("0aaaa")).ok);
  assert.ok((await penna("0aaaa", 0)).errore);
  assert.ok((await penna("-")).ok);
  assert.deepEqual(vedi().tratti, []);
  for (let i = 0; i < 128; i++) assert.ok((await penna("2ffff")).ok);
  assert.ok((await penna("2ffff")).errore);
  ctx.ora = s.scadenza;
  assert.ok((await penna("-")).errore);
  await M.scaduto(s, ctx);
  assert.equal(vedi().parola, "caffè");
  assert.deepEqual(s.giocatori.map(g => g.punti), [0, 0, 0]);
});
