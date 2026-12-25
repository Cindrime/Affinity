import test from "node:test";
import assert from "node:assert/strict";
import {storage} from "./ambiente.mjs";
import {accendiGiorno, atlanteClub, stellaVerificata} from "../eco/cielo_club.js";

test("Osservatorio condiviso, progresso anche nelle settimane incomplete, figure permanenti", async () => {
  const st = storage(), club = {nome:"Notte", creato:"2026-03-01"};
  const leggi = settimana => atlanteClub(st,club,settimana);
  assert.deepEqual((await leggi("2026-01")).osservatorio, {livello:0,prossima:4,contributi:0,collezione:{}});
  await assert.rejects(st.transaction(async txn => {
    await stellaVerificata(txn, club, "2026-01", "2026-01-01", "privato", "Mira");
    throw Error("rollback");
  }));
  assert.equal((await leggi("2026-01")).osservatorio.contributi,0);
  for (const [i, settimana] of ["2026-01","2026-05"].entries()) {
    for(let d=0; d<(i?5:1); d++) {
      const giorno = "2026-0"+(i+1)+"-0"+(d+1);
      const invii = Array.from({length: i ? 30 : 4}, (_,n) => () => accendiGiorno(st,club,settimana,giorno,"privato"+n,"Nick"+n));
      await Promise.all([...invii, invii[0]].map(f=>f()));
      const attuale = await leggi(settimana);
      assert.equal(attuale.osservatorio.livello,i ? [2,3,3,3,4][d] : 1);
      assert(!JSON.stringify(attuale).includes("privato"));
    }
  }
  const ora = await leggi("2026-05"), dopo = await leggi("2026-06");
  assert.deepEqual(ora.osservatorio, {livello:4,prossima:null,contributi:154,collezione:{Lira:1}});
  assert.equal(ora.archivio.length,0);
  assert.deepEqual(dopo.osservatorio,ora.osservatorio);
  assert.deepEqual(dopo.archivio,[ora.corrente]);
  assert.equal((await atlanteClub(st,{...club,creato:"2026-07-07"},"2026-06")).osservatorio.contributi,0);
});
