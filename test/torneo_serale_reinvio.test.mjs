import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("Torneo serale: lo stesso esito su due sessioni aggiorna la classifica una volta", async (t) => {
  const ora = Date.parse("2026-12-12T20:15:00Z");
  t.mock.timers.enable({ apis: ["Date"], now: ora });
  const app = crea();
  app.orologio.ora = ora;
  const giocatore = await app.giocatore("orioneserale");
  const accesso = await app.chiama("/api/acc/entra", {
    corpo: { chi: giocatore.nick, password: "password-lunga" },
  });
  assert.equal(accesso.status, 200);
  assert.equal(accesso.j.profilo.id, giocatore.id);
  assert.notEqual(accesso.j.token, giocatore.token);

  const sera = "2026-12-12";
  const enigmi = Array.from({ length: 5 }, (_, i) => `enigma-fittizio-${i + 1}`);
  await app.U.ctx.storage.put(`tsr:${sera}`, { enigmi, membri: {} });
  t.mock.method(app.U, "rispostaGiusta", (id, parola, lingua) =>
    id === enigmi[0] && ((lingua === "en" && parola === "moon") ||
      (lingua === "pt" && parola === "lua")));

  const prima = await app.chiama("/api/acc/serale", { token: giocatore.token, corpo: {} });
  assert.equal(prima.status, 200);
  assert.equal(prima.j.attivo, true);
  assert.deepEqual(prima.j.mio, { punti: 0, fatti: [] });

  const esito = { sera, indice: 0, enigma: enigmi[0], risolta: true, indizi: 2, secondi: 20 };
  const invia = (token, lingua, parola) => app.chiama("/api/acc/serale-esito", {
    token, corpo: { ...esito, lingua, parola },
  });
  const risposte = await Promise.all([
    invia(giocatore.token, "en", "moon"),
    invia(accesso.j.token, "pt", "lua"),
  ]);

  const mio = { punti: 95, fatti: [0] };
  const classifica = [{ nick: giocatore.nick, punti: 95, fatti: 1, io: true }];
  for (const risposta of risposte) {
    assert.equal(risposta.status, 200);
    assert.deepEqual(risposta.j.mio, mio);
    assert.deepEqual(risposta.j.classifica, classifica);
  }
  const dopo = await app.chiama("/api/acc/serale", { token: accesso.j.token, corpo: {} });
  assert.equal(dopo.status, 200);
  assert.deepEqual(dopo.j.mio, mio);
  assert.deepEqual(dopo.j.classifica, classifica);
});
