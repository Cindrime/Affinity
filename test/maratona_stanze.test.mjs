import test from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { enigmi, inLingua, internazionale, LINGUE_GIOCO, percorsi } from "../eco/percorsi.js";

const modalita = [
  { modo: "2v2" },
  { modo: "battaglia" },
  { modo: "2v2", variante: "intesa" },
  { modo: "battaglia", variante: "bluff" },
];
const posti = [0, 1, 2, 3];
const squadre = ["A", "B", "A", "B"];
const scelte = ["rischia", "indizio", "indizio", "rischia"];
// Una parola del catalogo riservata ai tentativi condivisi in Intesa.
const esca = [...enigmi.values()].find(e => e.parola === "matita");

async function partita({ a, avanza, giocatori, ids, modo, variante }) {
  const nomi = giocatori.map(g => g.nick);
  const punti = [0, 0, 0, 0];
  let codice;
  async function chiama(i, azione, dati = {}) {
    const { token, lingua } = giocatori[i];
    const { status, j } = await a.chiama("/api/acc/stanza-" + azione, {
      token, corpo: { codice, lingua, varianti: true, ...dati },
    });
    assert.equal(status, 200, JSON.stringify({ azione, i, lingua, dati, errore: j?.errore }));
    assert.equal(j.ok, true);
    return j.stanza;
  }
  const creata = await chiama(0, "crea", { modo, variante, enigmi: ids });
  codice = creata.codice;
  assert.match(codice, /^\d{5}$/);
  for (const i of [1, 2, 3]) await chiama(i, "entra");
  const avvio = await chiama(0, "avvia");
  assert.equal(avvio.modo, modo);
  assert.equal(avvio.variante, variante);
  assert.equal(avvio.totale, ids.length);
  assert.deepEqual(avvio.giocatori.map(g => g.nick), nomi);
  assert.deepEqual(avvio.giocatori.map(g => g.punti), punti);
  if (modo === "2v2") assert.deepEqual(avvio.giocatori.map(g => g.squadra), squadre);

  const esiti = [];
  for (const [round, enigma] of ids.entries()) {
    avanza(round === 0 ? 3000 : 6000);
    const stato = await chiama(0, "stato");
    assert.equal(stato.round, round);
    assert.equal(stato.enigma, enigma);
    assert.equal(stato.attesa, 0);
    const mossa = (i, dati) => chiama(i, "mossa", { round, enigma, ...dati });
    const risposte = giocatori.map(({ lingua }) => {
      const testo = inLingua(enigmi.get(enigma), lingua);
      if (lingua !== "it") assert.equal(testo.lingua, lingua);
      return testo.parola;
    });

    // I turni ruotano. Nelle due modalità individuali il quinto round
    // decide la classifica dopo quattro turni a punti complessivi pari.
    const ordine = posti.map(i => (round + i + (variante === "intesa" ? 1 : 0)) % 4);
    if (variante === "intesa") {
      const [primo, avversario, compagno] = ordine;
      const parola = inLingua(esca, giocatori[primo].lingua).parola;
      await mossa(primo, { parola });
      await mossa(primo, { azione: "passa", parola });
      assert.equal((await chiama(compagno, "stato")).intesa.ricevuta, parola);
      assert.equal((await chiama(avversario, "stato")).intesa.ricevuta, null);
    }
    if (variante === "bluff") {
      assert.equal(stato.bluff.fase, "scelta");
      for (const [j, i] of ordine.entries()) await mossa(i, { azione: scelte[j] });
      const { bluff } = await chiama(0, "stato");
      assert.equal(bluff.fase, "finale");
      assert.deepEqual(new Set(bluff.dichiarati), new Set([nomi[ordine[0]], nomi[ordine[3]]]));
    }

    // A 4, 8, 12 e 16 secondi le soluzioni valgono 129, 128, 127 e 126.
    // In Bluff sbagliano gli ultimi due, uno con indizio e uno a rischio.
    const atteso = { round, enigma, righe: [] };
    for (const [j, i] of ordine.entries()) {
      avanza(4000);
      const nick = nomi[i], valore = 129 - j;
      if (variante === "bluff") {
        const risolta = j < 2, premio = [15, 10, 0, -5][j];
        await mossa(i, { azione: "finale", parola: risolta ? risposte[i] : "zzzzqqqq" });
        atteso.righe.push({ nick, scelta: scelte[j], risolta, valore: risolta ? 100 : 0, punti: premio });
        punti[i] += premio;
      } else if (modo === "battaglia") {
        const premio = [10, 8, 6, 5][j];
        await mossa(i, { parola: risposte[i], risolta: true });
        atteso.righe.push({ nick, valore, punti: premio, posto: j + 1 });
        punti[i] += premio;
      } else {
        await mossa(i, { parola: risposte[i], risolta: true });
        atteso.righe[i] = { nick, squadra: squadre[i], valore, contributo: valore };
        if (j % 2 === 0) punti[i]++;
      }
    }
    if (modo === "2v2") {
      atteso.vince = squadre[ordine[0]];
      atteso.A = atteso.vince === "A" ? 256 : 254;
      atteso.B = atteso.vince === "B" ? 256 : 254;
    }
    esiti.push(atteso);
    const ultimo = round === ids.length - 1;
    for (const i of posti) {
      const vista = await chiama(i, "stato");
      assert.deepEqual(vista.esiti, esiti);
      assert.deepEqual(vista.giocatori.map(g => [g.nick, g.punti, g.uscito]), nomi.map((n, k) => [n, punti[k], false]));
      assert.equal(vista.finito, ultimo);
      assert.equal(vista.motivo, "");
      if (ultimo) {
        assert.equal(vista.enigma, null);
        assert.equal(vista.vince, modo === "battaglia" ? nomi[0] : variante === "intesa" ? "B" : "A");
        if (variante === "bluff") assert.deepEqual(vista.ordine, nomi);
      }
    }
  }
  if (modo === "battaglia") return [60, 40, 20, 0];
  return variante === "intesa" ? [0, 40, 0, 40] : [40, 0, 40, 0];
}

test("Una giornata online in memoria con quattro profili, 20 partite e 80 round", async t => {
  const rete = t.mock.method(globalThis, "fetch", () => assert.fail("Richiesta di rete esterna"));
  t.mock.timers.enable({ apis: ["Date"], now: Date.parse("2026-12-16T08:00:00Z") });
  const a = crea();
  function avanza(ms) {
    t.mock.timers.tick(ms);
    a.orologio.ora = Date.now();
  }
  avanza(0);
  const profili = [];
  for (const i of posti) profili.push({ ...await a.giocatore("maratona" + i), premi: [], lingue: new Set() });
  const catalogo = percorsi.classica.filter(id => internazionale(id) && id !== esca.id);
  const lingue = modalita.map(() => new Set());
  let round = 0;
  for (let giro = 0; giro < 5; giro++) {
    for (const [m, regole] of modalita.entries()) {
      const giocatori = posti.map(i => {
        const lingua = LINGUE_GIOCO[(i + m + giro) % LINGUE_GIOCO.length];
        const profilo = profili[(i + giro) % 4];
        profilo.lingue.add(lingua);
        lingue[m].add(lingua);
        return { ...profilo, lingua };
      });
      const quanti = regole.modo === "2v2" ? 3 : 5;
      const ids = catalogo.slice(round, round + quanti);
      assert.equal(ids.length, quanti);
      const titolo = [giro + 1, regole.variante ?? regole.modo, ...giocatori.map(g => g.lingua)].join(" · ");
      await t.test(titolo, async () => {
        const premi = await partita({ a, avanza, giocatori, ids, ...regole });
        for (const [i, g] of giocatori.entries()) {
          if (premi[i] && g.premi.length < 5) g.premi.push(premi[i]);
          const posta = await a.U.ctx.storage.get("r:" + g.id) ?? [];
          assert.deepEqual(posta.map(r => r.monete), g.premi, g.nick);
        }
      });
      round += quanti;
      avanza(20 * 60 * 1000);
    }
  }
  assert.equal(round, 80);
  assert.equal(new Set(catalogo.slice(0, round)).size, round);
  for (const viste of lingue) assert.deepEqual(viste, new Set(LINGUE_GIOCO));
  for (const g of profili) {
    assert.deepEqual(g.lingue, new Set(LINGUE_GIOCO));
    assert.equal(g.premi.length, 5);
  }
  assert.equal(rete.mock.callCount(), 0);
});
