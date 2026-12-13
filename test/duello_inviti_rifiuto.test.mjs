import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("Rifiutare un invito a duello lo chiude per entrambe le sessioni", async () => {
  const a = crea();
  const mittente = await a.giocatore("mittente");
  const invitato = await a.giocatore("invitato");
  const altro = await a.giocatore("altromittente");
  const acc = (azione, token, corpo) => a.chiama(`/api/acc/${azione}`, { token, corpo });

  for (const giocatore of [mittente, altro]) {
    const amicizia = await acc("amico-aggiungi", giocatore.token, { codice: invitato.nick });
    assert.equal(amicizia.status, 200);
  }
  const invito = await acc("duello-invita", mittente.token, { nick: invitato.nick, amichevole: true });
  const altroInvito = await acc("duello-invita", altro.token, { nick: invitato.nick, amichevole: true });
  assert.equal(invito.status, 200);
  assert.equal(altroInvito.status, 200);
  const { codice } = invito.j.duello;
  const codiceDaConservare = altroInvito.j.duello.codice;

  const accesso = await acc("entra", undefined, { chi: invitato.nick, password: "password-lunga" });
  assert.equal(accesso.status, 200);
  const secondaSessione = accesso.j.token;
  assert.ok(secondaSessione);
  assert.notEqual(secondaSessione, invitato.token);

  const prima = await acc("duello-inviti", invitato.token);
  assert.equal(prima.status, 200);
  assert.deepEqual(prima.j.inviti, [{ codice, da: mittente.nick }, { codice: codiceDaConservare, da: altro.nick }]);

  const rifiuto = await acc("duello-rifiuta", invitato.token, { codice, lingua: "en" });
  const reinvio = await acc("duello-rifiuta", secondaSessione, { codice, lingua: "pt" });
  assert.deepEqual(rifiuto, { status: 200, j: { ok: true } });
  assert.deepEqual(reinvio, rifiuto);
  for (const token of [invitato.token, secondaSessione]) {
    const rimasti = await acc("duello-inviti", token);
    assert.equal(rimasti.status, 200);
    assert.deepEqual(rimasti.j.inviti, [{ codice: codiceDaConservare, da: altro.nick }]);
  }

  const vista = await acc("duello-stato", mittente.token, { codice });
  assert.equal(vista.status, 200);
  assert.equal(vista.j.duello.rifiutato, true);
  assert.equal(vista.j.duello.iniziato, false);
  const esito = await acc("duello-entra", secondaSessione, { codice, lingua: "pt" });
  assert.equal(esito.status, 410);
  assert.deepEqual(Object.keys(esito.j), ["errore"]);
});
