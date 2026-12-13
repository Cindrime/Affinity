import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("Motto del Club via HTTP: permessi, limite del testo e stato al secondo accesso", async (t) => {
  const { chiama, giocatore } = crea();
  const capo = await giocatore("mottocapo");
  const vice = await giocatore("mottovice");
  const socio = await giocatore("mottosocio");
  const api = (rotta, token, corpo, lingua = "en") => chiama("/api/acc/" + rotta, {
    token, corpo, intestazioni: { "accept-language": lingua },
  });
  const nome = "Club prova motto";
  const mottoIniziale = "Una parola alla volta";
  const apertura = await api("club-crea", capo.token, { nome, motto: mottoIniziale });
  assert.equal(apertura.status, 200);
  for (const { token } of [vice, socio]) {
    const r = await api("club-entra", token, { nome });
    assert.equal(r.status, 200);
    assert.equal(r.j.club.nome, nome);
  }
  const nomina = await api("club-vice", capo.token, { nick: vice.nick });
  assert.equal(nomina.status, 200);

  async function club(token, lingua) {
    const r = await api("club", token, undefined, lingua);
    assert.equal(r.status, 200);
    return r.j.club;
  }

  const vietato = await api("club-modifica", socio.token, { motto: "Proposta del socio" }, "pt-BR");
  assert.equal(vietato.status, 403);
  assert.deepEqual(Object.keys(vietato.j), ["errore"]);
  assert.ok(vietato.j.errore.trim());
  t.diagnostic("pt-BR, modifica senza ruolo di gestione: " + vietato.j.errore);

  const prima = await club(capo.token, "en");
  assert.equal(prima.motto, mottoIniziale);
  const errato = await api("club-modifica", capo.token, { motto: "Cambio incompleto", sigla: "A" }, "pt-BR");
  assert.equal(errato.status, 400);
  assert.deepEqual(Object.keys(errato.j), ["errore"]);
  assert.ok(errato.j.errore.trim());
  t.diagnostic("pt-BR, sigla non valida: " + errato.j.errore);
  const dopoErrore = await club(capo.token, "en");
  assert.equal(dopoErrore.motto, mottoIniziale);
  assert.equal(dopoErrore.sigla, prima.sigla);

  const motto = "Parole, ação e idee. ".repeat(5);
  assert.ok(motto.length > 80);
  // dal #327 il server rifiuta i testi oltre il limite (l'app li ferma già a 80 caratteri)
  const troppo = await api("club-modifica", vice.token, { motto });
  assert.equal(troppo.status, 400);
  const modifica = await api("club-modifica", vice.token, { motto: motto.slice(0, 80) });
  assert.equal(modifica.status, 200);
  assert.equal(modifica.j.club.motto, motto.slice(0, 80));
  assert.deepEqual(modifica.j.club.diario, prima.diario);

  const accesso = await api("entra", undefined, {
    chi: vice.nick, password: "password-lunga",
  }, "pt-BR");
  assert.equal(accesso.status, 200);
  assert.ok(accesso.j.token);
  assert.notEqual(accesso.j.token, vice.token);
  const rilettura = await club(accesso.j.token, "pt-BR");
  assert.equal(rilettura.motto, modifica.j.club.motto);
  const reinvio = await api("club-modifica", accesso.j.token, { motto: motto.slice(0, 80) }, "pt-BR");
  assert.equal(reinvio.status, 200);
  assert.equal(reinvio.j.club.motto, rilettura.motto);
  assert.equal(reinvio.j.club.sigla, prima.sigla);
  assert.deepEqual(reinvio.j.club.diario, prima.diario);
  assert.equal((await club(socio.token, "en")).motto, rilettura.motto);
});
