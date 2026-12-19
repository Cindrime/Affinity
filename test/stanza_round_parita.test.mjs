import test from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

// 18/12: difetti trovati provando Battaglia e 2 contro 2 con 3 giocatori.
const ENIGMI = ["gen-0081176623181d6a7881", "gen-0167fa89102534468ef0", "gen-018acaf235bbb7368a9c", "gen-01b569a9993053bf381b", "gen-0743d2ce2c51e1a524e3"];
const PAROLE = ["candela", "bicchiere", "sorpresa", "forchetta", "pioggia"];

async function battaglia(t) {
  let ora = Date.parse("2026-12-18T21:00:00Z");
  t.mock.method(Date, "now", () => ora);
  const a = crea();
  const g = [await a.giocatore("battaglia1"), await a.giocatore("battaglia2"), await a.giocatore("battaglia3")];
  const s = await a.chiama("/api/acc/stanza-crea", { token: g[0].token, corpo: { modo: "battaglia", enigmi: ENIGMI } });
  const codice = s.j.stanza.codice;
  const chiama = (i, azione, extra = {}) => a.chiama("/api/acc/stanza-" + azione, { token: g[i].token, corpo: { codice, ...extra } });
  await chiama(1, "entra"); await chiama(2, "entra");
  const av = await chiama(0, "avvia");
  assert.equal(av.status, 200);
  ora += 3500;
  // come le app vere: ogni pochi secondi tutti chiedono lo stato della stanza
  const avanti = async (ms) => {
    for (let fatto = 0; fatto < ms;) { const p = Math.min(5000, ms - fatto); ora += p; fatto += p; for (const i of [0, 1, 2]) await chiama(i, "stato"); }
  };
  return { a, g, chiama, avanti };
}

test("La vittoria dell'enigma prima mandata due volte non fa partire nessuno dal 99% (app vecchia, senza round)", async (t) => {
  const { chiama, avanti } = await battaglia(t);
  // tutti e tre risolvono l'enigma 1: l'app manda la parola giusta (onMossa) e poi di nuovo a fine partita (onFine)
  for (const i of [0, 1, 2]) await chiama(i, "mossa", { best: 100, risolta: true, parola: PAROLE[0], lingua: "it" });
  let st = (await chiama(0, "stato")).j.stanza;
  assert.equal(st.round, 1, "chiuso l'enigma 1, si passa al 2");
  // il doppione arriva nella pausa e anche dopo l'inizio del round 2
  await chiama(0, "mossa", { best: 100, risolta: true, parola: PAROLE[0], lingua: "it" });
  await avanti(6500);
  await chiama(1, "mossa", { best: 100, risolta: true, parola: PAROLE[0], lingua: "it" });
  st = (await chiama(2, "stato")).j.stanza;
  assert.equal(st.round, 1);
  for (const x of st.giocatori) assert.equal(x.best, 0, "@" + x.nick + " non deve partire dal 99%");
});

test("Con il round mandato dall'app, una mossa del round prima non conta mai", async (t) => {
  const { chiama, avanti } = await battaglia(t);
  for (const i of [0, 1, 2]) await chiama(i, "mossa", { round: 0, best: 100, risolta: true, parola: PAROLE[0], lingua: "it" });
  await avanti(6500);
  await chiama(0, "mossa", { round: 0, best: 42, risolta: false });
  await chiama(0, "mossa", { round: 0, arreso: true, best: 42 });
  const st = (await chiama(0, "stato")).j.stanza;
  assert.equal(st.round, 1);
  assert.equal(st.giocatori.find((x) => x.io).best, 0);
});

test("Le rese in ritardo del round prima non chiudono un enigma che nessuno ha visto", async (t) => {
  const { chiama, avanti } = await battaglia(t);
  // round 1 finisce per tempo (2 minuti): le app mandano la resa qualche secondo dopo, quando il round 2 è già partito
  await avanti(121000);
  let st = (await chiama(0, "stato")).j.stanza;
  assert.equal(st.round, 1);
  await avanti(7000);
  // 19/12: con il ramo di Codex vince la sua regola (resa senza round accettata subito); le app
  // mandano sempre il round, quindi la resa tardiva del round 1 arriva con round 0 e va scartata.
  for (const i of [0, 1, 2]) await chiama(i, "mossa", { round: 0, best: 30, arreso: true });
  st = (await chiama(0, "stato")).j.stanza;
  assert.equal(st.round, 1, "l'enigma 2 resta in gioco");
  assert.equal(st.esiti.length, 1);
});

test("Battaglia: stessa affinità, stessi punti (pari merito)", async (t) => {
  const { chiama, avanti } = await battaglia(t);
  await chiama(0, "mossa", { round: 0, best: 75 });
  await chiama(1, "mossa", { round: 0, best: 75 });
  await chiama(2, "mossa", { round: 0, best: 40 });
  await avanti(121000);
  const st = (await chiama(0, "stato")).j.stanza;
  const righe = Object.fromEntries(st.esiti[0].righe.map((r) => [r.valore + ":" + r.nick, r.punti]));
  const punti = st.esiti[0].righe.map((r) => [r.valore, r.punti]).sort((x, y) => y[0] - x[0]);
  assert.deepEqual(punti, [[75, 10], [75, 10], [40, 6]], JSON.stringify(righe));
});
