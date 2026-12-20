import test from "node:test";
import assert from "node:assert/strict";
import formati from "../party/formati.json" with { type: "json" };
import * as M from "../eco/party_motore.js";
import { segna } from "../eco/party_missioni.js";

function gruppo(n, serata, missioni = true, sfide = true) {
  const ctx = { formati, ora: 1000, rnd: () => 0.27, servizi: {
    enigma: async ({usati}) => ({ id: String(usati.length), parola: "luna", indizi: ["maree", "cielo", "notte"] }),
    vicinanza: async () => 50,
  }};
  const s = M.nuovaStanza({ codice: "12345", ...ctx });
  s.serata = serata;
  s.opzioni = { missioni, sfide };
  for (let i=0; i<n; i++) M.entra(s, { id: "g"+i, nome: "Persona "+i, ora: ctx.ora });
  return { s, ctx, vista: g => M.vista(s,g,formati,ctx.ora) };
}

test("Tutte le scalette si chiudono anche senza risposte, con ogni combinazione di opzioni", async () => {
  for (const { id, round } of formati.serate) {
    for (let n=2; n<=10; n++) for (const missioni of [true,false]) for (const sfide of [true,false]) {
      const { s, ctx, vista } = gruppo(n,id,missioni,sfide);
      const attesi = round.filter(d => (!d.opzione || s.opzioni[d.opzione]) &&
        n >= (d.minGiocatori || M.TIPI[d.tipo].minGiocatori || 0));
      await M.avvia(s,ctx);
      let passi = 0;
      while (s.fase !== "fine") {
        assert(++passi <= 16 * round.length);
        assert(s.scadenza > ctx.ora);
        assert.equal(vista().missioni, undefined);
        assert.equal(!!vista(s.giocatori[0]).io.missione, missioni);
        ctx.ora = s.scadenza;
        await M.scaduto(s,ctx);
      }
      assert.deepEqual(s.storia.map(r => r.tipo), attesi.map(r => r.tipo), id);
      assert.equal(vista().missioni?.length, missioni ? n : undefined);
    }
  }
});

test("Ogni telefono vede solo la propria carta, voti privati e missioni rivelate al podio", async () => {
  const {s,ctx,vista} = gruppo(4,"spettacolo");
  await M.avvia(s,ctx);
  const t = s.giocatori.find(g => g.id === s.traditore);
  const altri = s.giocatori.filter(g => g !== t);
  assert(t && vista(t).io.missione.traditore);
  assert.equal(new Set(s.giocatori.map(g => vista(g).io.missione.testo)).size,4);
  assert(segna(s,t.id,true).ok);
  for (const g of [null,...altri]) assert(!JSON.stringify(vista(g)).includes(vista(t).io.missione.testo));
  while (s.round?.tipo !== "traditore" && s.fase !== "fine") await M.avanti(s,ctx);
  await M.avanti(s,ctx);
  assert.equal(s.fase,"vota");
  assert((await M.azione(s,t.id,{voto:t.id},ctx)).errore);
  await M.azione(s,t.id,{voto:altri[0].id},ctx);
  assert.equal(vista().round.mioVoto,undefined);
  assert.equal(vista(altri[0]).round.traditore,undefined);
  for (const g of altri) await M.azione(s,g.id,{voto:t.id},ctx);
  assert.equal(vista().round.scoperto,true);
  for (const g of altri) assert.equal(g.ultimiPunti,50);
  while (s.fase !== "fine") await M.avanti(s,ctx);
  assert(vista().missioni.find(m => m.traditore).fatta);
  assert(segna(s,t.id,false).errore);
});
