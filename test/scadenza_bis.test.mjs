import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {enigmi} from '../eco/percorsi.js';

for(const inizio of ['2026-03-28T11:00Z','2026-10-24T10:00Z']){
  test('Sfida · attraversamento cambio ora '+inizio,async t=>{
    const a=crea(), ora=Date.parse(inizio), fine=ora+72*3600000;
    await a.U.ctx.storage.put('config:sfida-diretta',{version:1,attivo:true});
    const url='/e/'+enigmi.keys().next().value+'?formato=json&avvio=1&ospite=1';
    const clock=t.mock.method(Date,'now',()=>ora);
    async function salta(query){
      const r=await a.chiama(url+query);
      assert.equal(r.status,200);
      return r.j.saltaIntroduzione;
    }
    for(const delta of [-3600000,-1,0,1]){
      clock.mock.mockImplementation(()=>fine+delta);
      assert.equal(await salta('&scade='+fine),delta<0);
      assert.equal(await salta('&scade='+fine+'&giocato=1'),false);
      assert.equal(await salta(''),true);
    }
  });
}
