import test from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("La Collezione mondiale conserva i ticket quando manca il risultato storico", async () => {
  const a = crea();
  const titolare = await a.giocatore("titolarecircuito");
  const altro = await a.giocatore("altrocircuito");
  const secondaSessione = await a.chiama("/api/acc/entra", {
    corpo: { chi: titolare.nick, password: "password-lunga" },
  });
  assert.equal(secondaSessione.status, 200);
  assert.equal(secondaSessione.j.profilo.id, titolare.id);
  assert.notEqual(secondaSessione.j.token, titolare.token);

  const st = a.U.ctx.storage;
  const chiave = "podio-circuito:" + titolare.id;
  const collezione = {
    mondiali: ["finaleprova", "finalevecchia"],
    utilizzati: { finalevecchia: "mondialeprova" },
  };
  const quando = "2026-12-05T09:00:00.000Z";
  const classifica = [
    { nick: titolare.nick, punti: 100 },
    { nick: "secondoprova", punti: 90 },
    { nick: "terzoprova", punti: 80 },
    { nick: "quartoprova", punti: 70 },
  ];
  await st.put(chiave, collezione);
  await st.put("tr:finaleprova", { risultato: { quando, classifica } });

  const leggi = (token, lingua) => a.chiama("/api/acc/collezione-mondiale", {
    token,
    intestazioni: { "accept-language": lingua },
  });
  const attesa = {
    status: 200,
    j: { biglietti: [
      { id: "finaleprova", nome: titolare.nick, data: quando, podio: classifica.slice(0, 3), usatoPer: null },
      { id: "finalevecchia", nome: titolare.nick, data: null, podio: [], usatoPer: "mondialeprova" },
    ] },
  };
  assert.deepEqual(await leggi(titolare.token, "en"), attesa);
  assert.deepEqual(await leggi(secondaSessione.j.token, "pt-BR"), attesa);
  assert.deepEqual(await leggi(altro.token, "fr"), { status: 200, j: { biglietti: [] } });
  assert.deepEqual(await st.get(chiave), collezione);
});
