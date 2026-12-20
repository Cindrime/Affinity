import test from "node:test";
import assert from "node:assert/strict";
import {crea} from "./ambiente.mjs";

function gara() {
  const a = crea();
  return (nome, dati = {}) => a.chiama("/api/daily/esito", {corpo: {
    dispositivo: "daily-test-" + nome, risolta: true, indizi: 5,
    tentativi: 4, secondi: 55, ...dati,
  }});
}

test("Daily: prima indizi, poi extra, tentativi e tempo. Il primo esito resta definitivo", async () => {
  const invia = gara();
  await invia("anna", {extra: 2, tentativi: 3});
  await invia("bruno"); // versione precedente
  await invia("carlo", {extra: 1, tentativi: 5});
  await invia("dora", {indizi: 4, tentativi: 6, secondi: 60});
  await invia("elena", {extra: 1, tentativi: 5, secondi: 45});
  const {status, j} = await invia("anna", {extra: 0, indizi: 1, tentativi: 1});
  assert.equal(status, 200);
  assert.equal(j.ripetuta, true);
  assert.equal(j.posizione, 5);
  assert.equal(j.su, 5);
  assert.deepEqual(j.primi.map(p => [p.indizi,p.extra,p.tentativi,p.posto]), [
    [4,0,6,1],[5,0,4,2],[5,1,5,3],[5,1,5,4],[5,2,3,5],
  ]);
  assert.ok(j.primi.every(p => p.chi === "ospite"));
});

test("Daily: un pari merito vale lo stesso posto anche fuori dai primi cinque", async () => {
  const invia = gara();
  for (let i=0; i<6; i++) {
    const {j} = await invia(i, {extra: 2});
    assert.equal(j.posizione, 1);
    assert.ok(j.primi.every(r => r.posto === 1));
  }
  assert.equal((await invia("settimo",{extra: 3})).j.posizione,7);
});

test("Daily: scarta gli extra impossibili senza consumare la partita", async () => {
  const invia = gara();
  for (const extra of [-1, 1.5, 5, "1", false, null]) {
    assert.equal((await invia("controllo",{extra})).status,400);
  }
  assert.equal((await invia("controllo",{extra:1,indizi:4})).status,400);
  const {j} = await invia("controllo",{extra:4});
  assert.equal(j.ripetuta,false);
  assert.equal(j.posizione,1);
});
