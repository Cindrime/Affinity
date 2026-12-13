import test from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("Ricerca club per nome e sigla con filtri combinati", async () => {
  const a = crea();
  const giocatore = await a.giocatore("lettoreclub");
  const club = [
    { nome: "Coralli Aurora", sigla: "AU9", aperto: true, postiOccupati: 29, xp: 36 },
    { nome: "Coralli Marea", sigla: "MA9", aperto: true, postiOccupati: 30, xp: 36 },
    { nome: "Coralli Luna", sigla: "LU9", aperto: false, postiOccupati: 2, xp: 36 },
    { nome: "Coralli Alba", sigla: "AL9", aperto: true, postiOccupati: 2, xp: 0 },
  ];
  for (const { nome, sigla, aperto, postiOccupati, xp } of club) {
    const membri = Array.from({ length: postiOccupati }, (_, i) => `${sigla}-membro-${i}`);
    await a.U.ctx.storage.put("cl:" + nome.toLowerCase(), { nome, sigla, aperto, xp, membri, capo: membri[0] });
  }

  const cerca = async (corpo, lingua = "it") => {
    const risposta = await a.chiama("/api/acc/club-cerca", {
      token: giocatore.token,
      corpo,
      intestazioni: { "accept-language": lingua },
    });
    assert.equal(risposta.status, 200);
    assert.equal(risposta.j.ok, true);
    return risposta.j.risultati;
  };
  const nomi = (risultati) => risultati.map((r) => r.nome).sort();

  assert.deepEqual(nomi(await cerca({ testo: "  CoRaLli  " })), club.map((c) => c.nome).sort());
  assert.deepEqual(nomi(await cerca({ testo: "coralli", aperti: true })), ["Coralli Alba", "Coralli Aurora", "Coralli Marea"]);
  assert.deepEqual(nomi(await cerca({ testo: "coralli", posti: true })), ["Coralli Alba", "Coralli Aurora", "Coralli Luna"]);
  assert.deepEqual(nomi(await cerca({ testo: "coralli", livello: 4 })), ["Coralli Aurora", "Coralli Luna", "Coralli Marea"]);

  const filtri = { testo: "coralli", aperti: true, posti: true, livello: 4 };
  const risultati = await cerca(filtri, "en");
  assert.deepEqual(risultati, [{
    nome: "Coralli Aurora",
    sigla: "AU9",
    stemma: { f: 0, s: 0, c1: 0, c2: 5 },
    membri: 29,
    punti: 0,
    motto: "",
    livello: 4,
    lega: 0,
    aperto: true,
    req: { livello: 0, duelli: 0 },
  }]);
  assert.deepEqual(await cerca(filtri, "pt-BR"), risultati);
  assert.deepEqual(await cerca({ testo: "  au9  " }), risultati);
  assert.deepEqual(await cerca({ testo: "au9x" }), []);
});
