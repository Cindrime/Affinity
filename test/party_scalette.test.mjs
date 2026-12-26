import test from "node:test";
import assert from "node:assert/strict";
import base from "../party/formati.json" with { type: "json" };
import { conMaratone } from "../eco/party_scalette.js";
import { estraiTesto } from "../eco/party_varieta.js";
import * as M from "../eco/party_motore.js";
import { Party, rottaParty } from "../eco/party.js";
import { storage } from "./ambiente.mjs";

const formati = conMaratone(base);
const servizi = {
  enigma: async ({ usati }) => ({ id: String(usati.length), parola: "vela", indizi: ["mare", "vento", "barca", "tela", "albero"] }),
  valuta: async ({ parola }) => parola === "?" ? null : { pct: 42, esatta: false },
};

function tavolo(id, n, opzioni = {}) {
  const ctx = { formati, ora: 1000, servizi, rnd: () => 0.1 };
  const s = M.nuovaStanza({ codice: "12345", ...ctx });
  // Come nelle sale vere: ritmo adattivo e varietà accesi.
  s.ritmoAttivo = s.varietaAttiva = true;
  s.serata = id;
  s.opzioni = opzioni;
  for (let i = 0; i < n; i++) M.entra(s, { id: "g" + i, ora: ctx.ora, nome: "Sole" + i });
  return { s, ctx, vista: i => M.vista(s, s.giocatori[i], formati, ctx.ora) };
}

test("Finali diversi e durate pubbliche coerenti con il tavolo di riferimento", () => {
  const chiusure = new Set(base.serate.map(s => s.round.at(-1).tipo));
  assert.ok(chiusure.size >= 12);
  for (const serata of base.serate) {
    const { vista } = tavolo(serata.id, 4);
    assert.equal(vista().serata.durata, serata.durata, serata.id);
    // In due la Telepatia assegna lo stesso punteggio. Deve esserci anche
    // una prova che può fare la differenza, perfino senza le sfide.
    if (serata.minimo === 2) assert(serata.round.some(r => r.tipo === "indovina" && !r.opzione));
  }
});

test("108 maratone da 2 a 10, con e senza missioni o sfide, fino al podio", async () => {
  for (const minuti of [30, 60, 90]) for (let n = 2; n <= 10; n++) {
    for (const sfide of [true, false]) for (const missioni of [true, false]) {
      const { s, ctx, vista } = tavolo("maratona" + minuti, n, { sfide, missioni });
      const round = M.definizioneSerata(s, formati).round;
      const tv = vista();
      assert.equal(tv.serata.durata, vista(0).serata.durata);
      assert(Math.abs(Number(tv.serata.durata.split(" ")[1]) - minuti) <= 1);
      assert.equal(tv.totale, round.length);
      assert.equal(round.filter(d => d.titolo.startsWith("Intervallo ")).length, minuti / 30 - 1);
      assert.equal(round.filter(d => d.tipo === "traditore").length, missioni && n >= 3 ? 1 : 0);
      assert.equal(round.at(-1).moltiplicatore, 2);
      for (const [i, d] of round.entries()) {
        assert.notEqual(d.tipo, round[i - 1]?.tipo);
        assert(!d.opzione || s.opzioni[d.opzione]);
        assert(!d.minGiocatori || n >= d.minGiocatori);
      }
      assert((await M.avvia(s, ctx)).ok);
      let passi = 0;
      while (s.fase !== "fine") {
        assert(++passi <= 16 * round.length);
        assert(s.scadenza > ctx.ora);
        ctx.ora = s.scadenza;
        await M.scaduto(s, ctx);
      }
      assert.equal(vista().numeroRound, tv.totale);
      assert(s.giocatori.every(g => g.punti === 0), "Nessun punto per il silenzio");
      assert.deepEqual(s.storia.map(r => r.tipo), round.map(d => d.tipo));
      assert.equal(vista().missioni?.length, missioni ? n : undefined);
    }
  }
});

test("Un’uscita e il ripristino dello stato non spostano i round già avviati", async () => {
  const { s, ctx } = tavolo("maratona60", 3);
  const iniziale = M.definizioneSerata(s, formati).round;
  await M.avvia(s, ctx);
  for (let i = 0; i < 10; i++) await M.avanti(s, ctx);
  M.esci(s, "g1");
  const copia = structuredClone(s);
  assert.deepEqual(M.definizioneSerata(copia, conMaratone(base)).round, iniziale);
  assert.equal(M.vista(copia, null, formati, ctx.ora).round.tipo, iniziale[copia.indice].tipo);
});

test("Nessuna ripetizione di spunti prima di esaurire il mazzo, memoria limitata", () => {
  const s = { varietaAttiva: true };
  const prova = () => estraiTesto(s, ["luna", "sole", "mare"], () => 0);
  assert.deepEqual(Array.from({ length: 3 }, prova), ["luna", "sole", "mare"]);
  assert.notEqual(prova(), "mare");
  for (let i = 0; i < 130; i++) estraiTesto(s, ["spunto " + i], () => 0);
  assert.equal(s.testiRecenti.length, 96);
});

test("Un tentativo a testa, errori del dizionario esclusi. L’ultimo invio chiude il round", async () => {
  const { s, ctx, vista } = tavolo("veloce", 2);
  s.indice = 2;
  await M.avvia(s, ctx);
  await M.avanti(s, ctx);
  const invia = (i, testo) => M.azione(s, "g" + i, { testo }, ctx);
  assert((await invia(0, "?")).sconosciuta);
  assert.equal(vista(0).round.tentativiRimasti, 1);
  assert((await invia(0, "barca")).ok);
  assert.equal(vista(0).round.tentativiRimasti, 0);
  assert.equal(vista(1).round.tentativiRimasti, 1);
  assert.equal(vista().round.tentativiRimasti, undefined);
  assert((await invia(0, "sole")).errore);
  const anticipo = ctx.ora;
  ctx.ora = s.scadenza;
  assert((await invia(1, "vento")).errore);
  ctx.ora = anticipo + 1;
  assert((await invia(1, "vento")).ok);
  assert.equal(s.fase, "svela");
  assert.equal(vista().round.soluzione, "vela");
});

test("TV senza risposte: ogni indizio ha una sveglia, nessuna soluzione prima del tempo", async () => {
  const env = { ASPETTO: { idFromName: x => x, get: () => ({
    fetch: () => Response.json({ regole: { "funzioni.party_palco": { valore: false } } }),
  }) } };
  const cfg = await (await rottaParty(new Request("https://localhost/api/party/config"), env)).json();
  assert.equal(cfg.serate.filter(d => d.id.startsWith("maratona")).length, 3);

  const memoria = storage(), tv = [];
  const ws = { deserializeAttachment: () => ({ ruolo: "tv" }), send: x => tv.push(JSON.parse(x).stato) };
  let ora = 100000;
  const p = Object.assign(new Party({ storage: memoria, getWebSockets: () => [ws] }, env), { servizi, adesso: () => ora });
  const a = await (await p.fetch(new Request("https://party/init", { method: "POST", body: '{"codice":"13579"}' }))).json();
  const comanda = (t, id) => p.gestisci({ ruolo: "tv", chiave: a.tv, azione: { t, id } });
  for (const nome of ["Nora", "Gigi"]) await p.gestisci({ azione: { t: "entra", nome } });
  assert.equal((await comanda("serata", "maratona30")).stato.palcoAttivo, false);
  await comanda("serata", "veloce");
  await comanda("avvia");
  while (p.s.indice < 2 || p.s.fase === "presenta") await comanda("avanti");
  const inizio = ora;
  assert.equal(tv.at(-1).round.indizi.length, 1);
  for (let k = 1; k <= 4; k++) {
    ora = await memoria.getAlarm();
    assert.equal(ora, inizio + 15000 * k);
    await p.alarm();
    assert.equal(tv.at(-1).round.indizi.length, k + 1);
    assert.equal(tv.at(-1).round.soluzione, undefined);
    assert.equal(tv.at(-1).fase, "gioco");
    assert.equal(p.vistaPer(p.s.giocatori[0].id).round.indizi, null);
  }
  ora = await memoria.getAlarm();
  assert.equal(ora, inizio + 75000);
  await p.alarm();
  assert.equal(tv.at(-1).round.soluzione, "vela");
});

test("Impostore, il bluff premia una vera associazione e una votazione della sala", async () => {
  for (const [associazione, voto, attesi] of [[false, true, 0], [true, false, 0], [true, true, 150]]) {
    const { s, ctx, vista } = tavolo("classica", 3);
    s.momentiAttivi = true;
    s.indice = 2;
    await M.avvia(s, ctx);
    await M.avanti(s, ctx);
    assert.equal(s.round.dati.impostore, "g0");
    if (associazione) await M.azione(s, "g0", { testo: "ondata" }, ctx);
    await M.avanti(s, ctx);
    await M.azione(s, "g0", { voto: "g1" }, ctx);
    if (voto) await M.azione(s, "g1", { voto: "g2" }, ctx);
    await M.avanti(s, ctx);
    assert.equal(s.fase, "svela");
    assert.equal(s.giocatori[0].punti, attesi);
    assert.equal(vista().round.senzaVerdetto, attesi === 0);
    assert.equal(s.storia[0].momento?.tipo, attesi ? "impostore" : undefined);
  }
});

// Contrappunto al test dei timeout. Qui i telefoni rispondono tutti, con
// parole e affinità di prova. L'asta ha stanze e ruoli dedicati nel suo test.
test("864 partite attive, da due a dieci telefoni, ogni scaletta arriva al podio", async () => {
  for (const { id } of formati.serate.filter(d => d.id !== "asta")) {
    for (let n = 2; n <= 10; n++) for (const sfide of [true, false]) for (const missioni of [true, false]) {
      const { s, ctx, vista } = tavolo(id, n, { missioni, sfide });
      ctx.servizi = { ...servizi, valuta: async ({ parola }) => ({ esatta: parola === "vela", pct: 100 }) };
      const totale = vista().totale;
      const nomi = s.giocatori.map(g => g.id);
      async function invia(chi, azione) {
        ctx.ora += 200;
        const r = await M.azione(s, chi, azione, ctx);
        assert.ok(r.ok, [id, n, s.round?.tipo, chi, r.errore].join(" "));
      }
      assert((await M.avvia(s, ctx)).ok);
      let passi = 0;
      while (s.fase !== "fine") {
        assert(++passi < totale * 18);
        const { tipo, dati } = s.round, fase = s.fase;
        if (["presenta", "svela", "classifica"].includes(fase) || (tipo === "momento" && fase === "gioco")) {
          ctx.ora = s.scadenza;
          await M.scaduto(s, ctx);
        } else if (tipo === "storia") {
          await invia(dati.protagonista, { testo: "Il gatto salì a bordo." });
        } else if (tipo === "processo" && fase === "gioco") {
          await invia(dati.protagonista, { testo: "Ero sul ponte." });
        } else if (fase === "ultima") {
          await invia(dati.impostore, { testo: "vela" });
        } else if (fase === "scelta") {
          await invia(dati.sceglie, { scelta: 0 });
        } else if (tipo === "disegno") {
          await invia(dati.artista, { scelta: s.scadenza + "/0/00000ffff" });
          for (const g of nomi) if (g !== dati.artista) await invia(g, { testo: dati.parola });
        } else {
          for (const [j, g] of nomi.entries()) {
            if (tipo === "processo" || tipo === "non_ridere") {
              if (g !== dati.protagonista) await invia(g, { scelta: j % 2 });
            } else if (tipo === "mimo") {
              if (g !== dati.protagonista) await invia(g, { testo: dati.spunto });
            } else if (tipo === "chi_di_noi" || fase === "vota") {
              const voto = tipo === "impostore" && dati.impostore !== g ? dati.impostore : nomi[(j + 1) % n];
              await invia(g, { voto });
            } else if (tipo === "impostore") await invia(g, { testo: "mare" });
            else if (tipo === "scrivi_vota") await invia(g, { testo: "Una battuta " + j });
            else await invia(g, { testo: "vela" });
          }
          assert.notEqual(s.fase, fase, id + " " + tipo);
        }
      }
      assert.equal(s.storia.length, totale, id);
      assert.equal(vista().totale, totale);
      assert(s.giocatori.every(g => g.punti > 0));
    }
  }
});
