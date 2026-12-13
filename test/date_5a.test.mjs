import test from "node:test";
import assert from "node:assert/strict";
import {mezzanotteRoma,romaGiorno} from "../eco/temi_feste.js";
import {temaSettimana} from "../eco/tema_settimana.js";
import {orariQualificazioni} from "../eco/qualificazioni.js";
import {piuGiorni} from "../eco/imbuto.js";
test("giorni civili a Roma, anno bisestile, fine anno e cambi di ora",()=>{
  for(const [g,h] of [["2026-03-29",23],["2026-10-25",25],["2026-12-31",24],["2028-02-29",24]]){
    const t=Date.parse(mezzanotteRoma(g));
    assert.equal(romaGiorno(new Date(t-1)),piuGiorni(g,-1));
    assert.equal(romaGiorno(new Date(t)),g);
    assert.equal(Date.parse(mezzanotteRoma(piuGiorni(g,1)))-t,h*3600000);
  }
  const capodanno=new Date("2026-12-31T23:00Z");
  assert.equal(temaSettimana(capodanno).dal,"2026-12-28");
  assert.equal(orariQualificazioni(+capodanno)[0].settimana,"2026-12-28");
});
