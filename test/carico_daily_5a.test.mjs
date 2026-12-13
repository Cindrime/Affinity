import test from "node:test";
import assert from "node:assert/strict";
import {crea} from "./ambiente.mjs";

test("Daily locale, quattro gruppi da cinque ospiti e ripetizioni",async t=>{
  t.mock.timers.enable({apis:["Date"],now:Date.parse("2026-12-31T22:59Z")});
  const a=crea();
  const invia=i=>a.chiama("/api/daily/esito",{corpo:{dispositivo:"ospite-test-"+i,risolta:true,indizi:2,tentativi:2,secondi:15}});
  const inizio=performance.now();
  for(let gruppo=0;gruppo<4;gruppo++){
    const ids=Array.from({length:5},(_,i)=>5*gruppo+i);
    for(const via of ["/api/daily","/api/daily/archivio"]){
      const risposte=await Promise.all(ids.map(()=>a.chiama(via)));
      for(const r of risposte){
        assert.equal(r.status,200);
        assert.deepEqual(r.j,risposte[0].j);
      }
    }
    for(const ripetuta of [false,true]){
      for(const r of await Promise.all(ids.map(invia))){
        assert.equal(r.status,200);
        assert.equal(r.j.ripetuta,ripetuta);
        assert.equal(r.j.giorno,"2026-12-31");
        assert.ok(r.j.primi.every(x=>x.chi==="ospite"));
      }
    }
  }
  assert.equal((await invia(0)).j.su,20);
  t.mock.timers.tick(60000);
  const dopo=await invia(0);
  assert.equal(dopo.j.giorno,"2027-01-01");
  assert.equal(dopo.j.su,1);
  t.diagnostic("82 richieste in memoria, ms "+Math.round(performance.now()-inizio));
});
