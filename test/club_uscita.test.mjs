import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("L'uscita del capo passa il ruolo al membro rimasto anche con un reinvio", async () => {
  const a = crea();
  const capo = await a.giocatore("fondatore");
  const membro = await a.giocatore("membro");
  const club = "Lente Stellare";

  const creazione = await a.chiama("/api/acc/club-crea", { token: capo.token, corpo: { nome: club } });
  assert.equal(creazione.status, 200);
  assert.equal(creazione.j.club.ruolo, "capo");
  const ingresso = await a.chiama("/api/acc/club-entra", { token: membro.token, corpo: { nome: club } });
  assert.equal(ingresso.status, 200);
  assert.equal(ingresso.j.club.ruolo, "membro");

  const accesso = await a.chiama("/api/acc/entra", {
    corpo: { chi: capo.nick, password: "password-lunga" },
  });
  assert.equal(accesso.status, 200);
  assert.notEqual(accesso.j.token, capo.token);
  const secondaSessione = { token: accesso.j.token, intestazioni: { "accept-language": "pt-BR" } };

  const uscita = await a.chiama("/api/acc/club-esci", { token: capo.token, corpo: {} });
  assert.equal(uscita.status, 200);
  assert.equal(uscita.j.club, null);

  const lettura = await a.chiama("/api/acc/club", secondaSessione);
  assert.equal(lettura.status, 200);
  assert.equal(lettura.j.club, null);
  const reinvio = await a.chiama("/api/acc/club-esci", { ...secondaSessione, corpo: {} });
  assert.equal(reinvio.status, 404);
  assert.deepEqual(Object.keys(reinvio.j), ["errore"]);

  const vista = await a.chiama("/api/acc/club", { token: membro.token });
  assert.equal(vista.status, 200);
  assert.equal(vista.j.club.nome, club);
  assert.equal(vista.j.club.ruolo, "capo");
  assert.deepEqual(vista.j.club.membri.map(({ nick, ruolo }) => ({ nick, ruolo })), [
    { nick: membro.nick, ruolo: "capo" },
  ]);
});
