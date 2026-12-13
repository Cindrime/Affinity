import assert from "node:assert/strict";
import { test } from "node:test";
import { crea } from "./ambiente.mjs";

test("categorie pubbliche: archivio vuoto e richiesta senza account", async () => {
  const a = crea();
  a.env.ASSETS.fetch = async () => Response.json({ versione: 1, tassonomia: {}, parole: {} });

  const risposta = await a.chiama("/api/categorie?leggero=1");
  assert.equal(risposta.status, 200);
  assert.deepEqual(risposta.j, { versione: 1, tassonomia: {}, conteggi: {}, senzaCategoria: 0, proposte: 0 });
});

test("categorie pubbliche: il formato leggero omette le parole e conserva le sottocategorie uniche", async () => {
  const a = crea();
  const parole = { aquila: ["Natura", "Uccelli"] };
  a.env.ASSETS.fetch = async richiesta => {
    assert.equal(new URL(richiesta.url).pathname, "/contenuti/categorie.json");
    return Response.json({ versione: 1, tassonomia: { Natura: ["Uccelli"] }, parole });
  };
  const conteggi = { Natura: { Uccelli: 2, Fiori: 1 } };
  a.env.RACCOLTA.get = () => ({
    fetch: async richiesta => {
      assert.equal(new URL(richiesta.url).pathname, "/api/categorie-stato");
      return Response.json({
        extra: { Natura: ["Uccelli", "Fiori", "Fiori"], Arte: ["Teatro"] },
        conteggi,
        senzaCategoria: 1,
        proposte: 2,
      });
    },
  });
  const attesa = {
    versione: 1,
    tassonomia: { Natura: ["Uccelli", "Fiori"], Arte: ["Teatro"] },
    conteggi,
    senzaCategoria: 1,
    proposte: 2,
  };

  for (const lingua of ["it", "en", "es", "fr", "de", "pt-BR", "zz", "pt-BR"]) {
    const risposta = await a.chiama("/api/categorie?leggero=1", { intestazioni: { "Accept-Language": lingua } });
    assert.equal(risposta.status, 200, lingua);
    assert.deepEqual(risposta.j, attesa, lingua);
  }
  for (const query of ["", "?leggero=", "?leggero=0"]) {
    const risposta = await a.chiama("/api/categorie" + query);
    assert.equal(risposta.status, 200, query);
    assert.deepEqual(risposta.j, { ...attesa, parole }, query);
  }
});
