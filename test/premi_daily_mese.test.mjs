import test from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

const giorno = n => "2026-12-" + String(n).padStart(2, "0");
const partita = (n, extra = {}) => ({ id: "aehtra-" + n, m: "daily", r: true, q: giorno(n) + "T10:00", ...extra });
async function prova() {
  const a = crea(), st = a.U.ctx.storage;
  a.orologio.ora = Date.parse("2026-12-25T12:00:00Z");
  const g = await a.giocatore("marta");
  return {
    a, st, g,
    salva: storico => st.put("d:" + g.id, { dati: { nativa: { ultimaDaily: "2026-12-25", storico } } }),
    posta: async (corpo = { badgeDaily: true }) => {
      const r = await a.chiama("/api/acc/regali", { token: g.token, corpo });
      assert.equal(r.status, 200);
      return r.j.regali.filter(x => x.oggetto);
    },
  };
}

test("badge del Daily a 4, 12 e 24 giorni risolti nel mese, una volta sola e senza monete", async () => {
  const { a, st, g, salva, posta } = await prova();
  const giorni = n => Array.from({ length: n }, (_, i) => partita(i + 1));
  await salva([...giorni(3), partita(3), partita(5, { r: false }), partita(6, { m: "libera" }),
    partita(7, { q: "2026-11-30T10:00" }), partita(8, { q: "2026-12-26T10:00" })]);
  assert.deepEqual(await posta(), []);

  await salva(giorni(4));
  const [primo] = await posta({ badgeDaily: true, lingua: "en" });
  assert.equal(primo.oggetto, "daily-mese-4");
  assert.equal(primo.monete, 0);
  assert.match(primo.messaggio, /4 days/);
  await a.chiama("/api/acc/regali-ok", { token: g.token, corpo: { ids: [primo.id] } });
  assert.deepEqual(await posta(), []);

  // lo storico dell'app può perdere le partite vecchie: il registro del server le tiene
  await salva(Array.from({ length: 20 }, (_, i) => partita(i + 5)));
  assert.deepEqual((await posta()).map(x => x.oggetto).sort(), ["daily-mese-12", "daily-mese-24"]);

  a.orologio.ora = Date.parse("2027-01-10T12:00:00Z");
  await salva([]);
  await posta();
  assert.equal((await st.get("daily-risolti:" + g.id)).mese, "2026-12");
  assert.equal(await st.get("eco:" + g.id).then(x => x?.saldo ?? 0), 0);
});

test("badge del Daily: le app vecchie non li ricevono, l'interruttore li spegne, l'account cancellato li perde", async () => {
  const { a, st, g, salva, posta } = await prova();
  await salva([1, 2, 3, 4].map(n => partita(n)));
  await st.put("cfg:premi-daily:v1", { version: 1, attivo: false });
  assert.deepEqual(await posta(), []);
  await st.put("cfg:premi-daily:v1", { version: 1, attivo: true });
  assert.deepEqual(await posta({}), []);
  assert.equal((await posta()).length, 1);
  await a.chiama("/api/acc/elimina-account", { token: g.token, corpo: { conferma: "ELIMINA" } });
  assert.equal([...(await st.list({ prefix: "premi-daily:" })).keys()].length, 0);
  assert.equal(await st.get("daily-risolti:" + g.id), undefined);
});
