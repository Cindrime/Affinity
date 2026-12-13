import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("Club: il vice può scegliere e rimuovere un rivale valido", async () => {
  const { chiama, giocatore } = crea();
  const capo = await giocatore("caporivale");
  const vice = await giocatore("vicerivale");
  const socio = await giocatore("sociorivale");
  const esterno = await giocatore("altrocapo");
  const club = "Le Stelle del Nord";
  const rivale = "Le Lune del Sud";

  const api = (rotta, utente, corpo, lingua = "en") => chiama("/api/acc/" + rotta, {
    token: utente?.token, corpo, intestazioni: { "accept-language": lingua },
  });
  const scegli = (utente, nome, lingua) => api("club-rivale", utente, { nome }, lingua);
  const soloErrore = (risposta, status) => {
    assert.equal(risposta.status, status);
    assert.deepEqual(Object.keys(risposta.j), ["errore"]);
  };

  assert.equal((await api("club-crea", capo, { nome: club })).status, 200);
  assert.equal((await api("club-crea", esterno, { nome: rivale })).status, 200);
  for (const utente of [vice, socio]) {
    assert.equal((await api("club-entra", utente, { nome: club })).status, 200);
  }
  assert.equal((await api("club-vice", capo, { nick: vice.nick })).status, 200);
  const accesso = await api("entra", null, { chi: vice.nick, password: "password-lunga" }, "pt-BR");
  assert.equal(accesso.status, 200);
  const secondoAccesso = { token: accesso.j.token };
  assert.notEqual(secondoAccesso.token, vice.token);

  soloErrore(await scegli(null, rivale), 401);
  soloErrore(await scegli(socio, rivale), 403);
  soloErrore(await scegli(vice, club.toUpperCase()), 404);
  soloErrore(await scegli(secondoAccesso, "Club inesistente", "pt-BR"), 404);

  const scelta = await scegli(vice, " " + rivale.toUpperCase() + " ");
  assert.equal(scelta.status, 200);
  assert.equal(scelta.j.club.rivale.nome, rivale);
  const reinvio = await scegli(secondoAccesso, " " + rivale.toUpperCase() + " ", "pt-BR");
  assert.equal(reinvio.status, 200);
  assert.deepEqual(reinvio.j.club.rivale, scelta.j.club.rivale);
  const altroClub = await api("club", esterno);
  assert.equal(altroClub.status, 200);
  assert.equal(altroClub.j.club.rivale, null);

  const rimozione = await scegli(vice, "");
  assert.equal(rimozione.status, 200);
  assert.equal(rimozione.j.club.rivale, null);
  const rimozioneRipetuta = await scegli(secondoAccesso, "", "pt-BR");
  assert.equal(rimozioneRipetuta.status, 200);
  assert.equal(rimozioneRipetuta.j.club.rivale, null);
  assert.deepEqual(rimozioneRipetuta.j.club.diario, rimozione.j.club.diario);
});
