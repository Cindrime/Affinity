import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
for(const [fuso,ora,attesi] of [
  ['Europe/Rome','2026-12-12T23:00Z',['2026-12-12','2026-12-13']],
  ['America/New_York','2026-12-13T05:00Z',['2026-12-13','2026-12-13']],
  ['Asia/Tokyo','2026-12-12T15:00Z',['2026-12-12','2026-12-12']]
]) test('Risposte Daily alle 23:59:59 e 00:00:01 · '+fuso,async t=>{
  t.mock.timers.enable({apis:['Date'],now:Date.parse(ora)-1000});
  const a=crea();
  async function invia(){
    const r=await a.chiama('/api/daily/esito',{intestazioni:{'x-timezone':fuso},corpo:{
      dispositivo:'fuso-prova',enigma:'gen-catalogo',risolta:true,indizi:2,tentativi:2,secondi:20}});
    assert.equal(r.status,200);
    return r.j;
  }
  const prima=await invia();
  t.mock.timers.tick(2000);
  const dopo=await invia();
  assert.deepEqual([prima.giorno,dopo.giorno],attesi);
  assert.equal(dopo.ripetuta,attesi[0]===attesi[1]);
});
