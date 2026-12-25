import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("sfida tra amici: esiti visibili dopo aver giocato e reinvio senza un secondo premio", async () => {
  const a = crea();
  const primo = await a.giocatore("stellanord");
  const secondo = await a.giocatore("stellasud");
  await a.U.ctx.storage.put({
    ["am:" + primo.id]: [secondo.id],
    ["am:" + secondo.id]: [primo.id],
  });
  const [enigma] = await a.enigmi(1);
  const scheda = await a.R.ctx.storage.get("q:000000001"), { parola } = scheda;
  // chi sfida gioca in inglese: l'enigma deve esserci anche lì, sennò il server lo cambia
  await a.R.ctx.storage.put("q:000000001", { ...scheda, portata: "internazionale", lingue: Object.fromEntries(["it", "en", "pt"].map((l) => [l,
    { accettate: [parola], indizi: ["Uno.", "Due.", "Tre.", "Quattro.", "Cinque."] }])) });
  const chiama = (rotta, token, corpo) => a.chiama("/api/acc/" + rotta, { token, corpo });

  const inizio = await chiama("sfida-crea", primo.token, {
    nick: secondo.nick, enigma, lingua: "en",
  });
  assert.equal(inizio.status, 200);
  const { id } = inizio.j.sfida;
  const vittoria = { id, risolta: true, parola, indizi: 2, tentativi: 3, secondi: 20 };
  const esitoPrimo = await chiama("sfida-esito", primo.token, { ...vittoria, lingua: "en" });
  assert.equal(esitoPrimo.status, 200);
  assert.equal(esitoPrimo.j.sfida.esito, null);
  assert.equal(esitoPrimo.j.sfida.suo, null);

  const inAttesa = await chiama("sfide", secondo.token);
  assert.equal(inAttesa.status, 200);
  const [sfidaInAttesa] = inAttesa.j.sfide;
  assert.equal(sfidaInAttesa.id, id);
  assert.deepEqual(sfidaInAttesa.suo, { fatto: true });

  const esitoSecondo = await chiama("sfida-esito", secondo.token, {
    id, risolta: true, parola, indizi: 3, tentativi: 5, secondi: 35, lingua: "pt-BR",
  });
  assert.equal(esitoSecondo.status, 200);
  assert.equal(esitoSecondo.j.sfida.esito, "persa");
  assert.deepEqual(esitoSecondo.j.sfida.suo, esitoPrimo.j.sfida.mio);

  const altroDispositivo = await chiama("entra", undefined, {
    chi: primo.nick, password: "password-lunga", lingua: "pt-BR",
  });
  assert.equal(altroDispositivo.status, 200);
  assert.ok(altroDispositivo.j.token);
  assert.notEqual(altroDispositivo.j.token, primo.token);
  const ripetuto = await chiama("sfida-esito", altroDispositivo.j.token, { ...vittoria, lingua: "pt-BR" });
  assert.equal(ripetuto.status, 200);
  assert.equal(ripetuto.j.sfida.esito, "vinta");
  assert.deepEqual(ripetuto.j.sfida.mio, esitoPrimo.j.sfida.mio);
  assert.deepEqual(ripetuto.j.sfida.suo, esitoSecondo.j.sfida.mio);

  const posta = await chiama("regali", primo.token);
  assert.equal(posta.status, 200);
  assert.deepEqual(posta.j.regali.map((r) => r.monete), [30]);
});
