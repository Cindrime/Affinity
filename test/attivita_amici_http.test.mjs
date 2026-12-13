import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Attività amici via HTTP: ambito, ordine, limite e scadenza della sessione", async () => {
  const { chiama, giocatore, U, orologio } = crea();
  const rotta = "/api/acc/attivita-amici";
  const inizioSessione = orologio.ora;
  const lettore = await giocatore("lettoretest");
  const amici = [];
  for (const nome of ["amicoalfa", "amicobeta", "amicogamma"]) {
    amici.push(await giocatore(nome));
  }
  const estraneo = await giocatore("estraneotest");
  const st = U.ctx.storage;
  const leggi = (token, lingua) => chiama(rotta, {
    token,
    intestazioni: { "accept-language": lingua },
  });
  const evento = (n) => ({
    t: new Date(Date.UTC(2026, 11, 1, 12, n)).toISOString(),
    testo: "Attività fittizia " + n,
  });

  await st.put("fe:" + estraneo.id, [evento(55)]);
  assert.deepEqual(await leggi(lettore.token, "en"), { status: 200, j: { attivita: [] } });

  await st.put("am:" + lettore.id, amici.map(amico => amico.id));
  for (const [i, amico] of amici.entries()) {
    const eventi = Array.from({ length: 15 }, (_, j) => evento(j * 3 + i));
    await st.put("fe:" + amico.id, eventi);
  }
  const ultimiQuaranta = Array.from({ length: 40 }, (_, i) => {
    const n = 44 - i;
    return { nick: amici[n % 3].nick, ...evento(n) };
  });
  const attesa = { status: 200, j: { attivita: ultimiQuaranta } };
  assert.deepEqual(await leggi(lettore.token, "en"), attesa);

  orologio.ora += 1000;
  const nuovoAccesso = await chiama("/api/acc/entra", {
    corpo: { chi: lettore.nick, password: "password-lunga" },
  });
  assert.equal(nuovoAccesso.status, 200);
  assert.equal(nuovoAccesso.j.profilo.id, lettore.id);
  const secondoToken = nuovoAccesso.j.token;
  assert.ok(secondoToken);
  assert.notEqual(secondoToken, lettore.token);
  assert.deepEqual(await leggi(secondoToken, "pt-BR"), attesa);

  const senzaSessione = await leggi(undefined, "pt-BR");
  assert.equal(senzaSessione.status, 401);
  assert.deepEqual(Object.keys(senzaSessione.j), ["errore"]);
  assert.ok(senzaSessione.j.errore);

  orologio.ora = inizioSessione + 30 * 24 * 60 * 60 * 1000;
  assert.deepEqual(await leggi(lettore.token, "pt-BR"), senzaSessione);
  assert.deepEqual(await leggi(secondoToken, "pt-BR"), attesa);
});
