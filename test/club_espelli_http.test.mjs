import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("Club: il vice può espellere un socio una volta sola, con una sola notifica", async () => {
  const { chiama, giocatore } = crea();
  const capo = await giocatore("fondatrice");
  const vice = await giocatore("viceuno");
  const altroVice = await giocatore("vicedue");
  const socio = await giocatore("sociorosso");
  const nome = "Giro del Sole";

  const api = (rotta, utente, corpo, lingua = "en") => chiama("/api/acc/" + rotta, {
    token: utente?.token, corpo, intestazioni: { "accept-language": lingua },
  });
  const espelli = (agente, destinatario, lingua) =>
    api("club-espelli", agente, { nick: destinatario.nick }, lingua);

  assert.equal((await api("club-crea", capo, { nome })).status, 200);
  for (const utente of [vice, altroVice, socio]) {
    assert.equal((await api("club-entra", utente, { nome })).status, 200);
  }
  for (const utente of [vice, altroVice]) {
    assert.equal((await api("club-vice", capo, { nick: utente.nick })).status, 200);
  }
  const accesso = await api("entra", null, { chi: vice.nick, password: "password-lunga" }, "pt-BR");
  assert.equal(accesso.status, 200);
  const secondaSessione = { token: accesso.j.token };
  assert.notEqual(secondaSessione.token, vice.token);

  const posta = async (utente) => {
    const risposta = await api("regali", utente);
    assert.equal(risposta.status, 200);
    return risposta.j.regali;
  };
  const vista = async (utente, lingua) => {
    const risposta = await api("club", utente, undefined, lingua);
    assert.equal(risposta.status, 200);
    return risposta.j.club;
  };
  const errore = (risposta, status, messaggio) => {
    assert.equal(risposta.status, status);
    assert.deepEqual(risposta.j, { errore: messaggio });
  };

  const prima = await vista(vice);
  const postaPrima = await posta(socio);
  assert.equal(prima.ruolo, "vice");
  assert.equal(prima.membri.length, 4);
  const anonimo = await espelli(null, socio);
  assert.equal(anonimo.status, 401);
  assert.deepEqual(Object.keys(anonimo.j), ["errore"]);
  const vietato = "Non puoi togliere questo giocatore.";
  errore(await espelli(socio, vice), 403, vietato);
  errore(await espelli(vice, capo), 403, vietato);
  errore(await espelli(secondaSessione, altroVice, "pt-BR"), 403, vietato);
  const dopoRifiuti = await vista(vice);
  assert.deepEqual(dopoRifiuti.membri, prima.membri);
  assert.deepEqual(dopoRifiuti.diario, prima.diario);
  assert.deepEqual(await posta(socio), postaPrima);

  const rimozione = await espelli(vice, socio);
  assert.equal(rimozione.status, 200);
  assert.equal(rimozione.j.ok, true);
  const dopo = await vista(secondaSessione, "pt-BR");
  assert.deepEqual(dopo.membri.map(({ nick, ruolo }) => [nick, ruolo]), [
    [capo.nick, "capo"], [vice.nick, "vice"], [altroVice.nick, "vice"],
  ]);
  assert.equal(await vista(socio), null);
  assert.equal(dopo.diario.length, prima.diario.length + 1);
  assert.equal(dopo.diario[0].testo, "@" + socio.nick + " è stato tolto dal club");

  const postaDopo = await posta(socio);
  assert.equal(postaDopo.length, postaPrima.length + 1);
  assert.equal(postaDopo.filter(({ messaggio }) => messaggio === "Sei stato tolto dal club «" + nome + "».").length, 1);
  errore(await espelli(secondaSessione, socio, "pt-BR"), 404, "Giocatore non trovato nel club.");
  const dopoReinvio = await vista(vice);
  assert.deepEqual(dopoReinvio.membri, dopo.membri);
  assert.deepEqual(dopoReinvio.diario, dopo.diario);
  assert.deepEqual(await posta(socio), postaDopo);
});
