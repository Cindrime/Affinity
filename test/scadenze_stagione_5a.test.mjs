import test from 'node:test';
import assert from 'node:assert/strict';
import {stagioneDi} from '../eco/config.js';
import {crea} from './ambiente.mjs';

for(const [n,al,ora] of [[1,'2026-12-27',23],[5,'2027-04-18',22]]){
  const fine=Date.parse(al+'T'+ora+':00Z');
  test('Stagione '+n+': fine dichiarata e cambio effettivo coincidono',()=>{
    assert.equal(stagioneDi(fine-1).n,n);
    assert.equal(stagioneDi(fine).n,n+1);
    assert.equal(stagioneDi(fine-1).fine,fine);
  });
  test('Premio del '+al+' visibile fino alla mezzanotte italiana',async()=>{
    const a=crea();
    await a.U.ctx.storage.put('eventi:v1',{versione:1,attivo:true,eventi:[{dal:al,al,attivo:true,premio:10}]});
    for(const fuso of ['Pacific/Honolulu','Europe/Rome','Pacific/Kiritimati']){
      for(const [t,attesi] of [[fine-86400001,[]],[fine-86400000,[10]],[fine-1,[10]],[fine,[]]]){
        a.U.adesso=()=>t;
        const r=await a.chiama('/api/eventi',{intestazioni:{'x-timezone':fuso}});
        assert.deepEqual(r.j.eventi.map(e=>e.premio),attesi);
      }
    }
  });
}
