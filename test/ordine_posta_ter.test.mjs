import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
test('Posta HTTP conserva ordine di inserimento anche a parità di istante',async()=>{
  const a=crea(),g=await a.giocatore('lettere');
  const date=['2026-02-01T10:00:00Z','2026-02-01T11:00:00+01:00','2026-02-01T05:00:00-05:00'];
  assert.equal(new Set(date.map(Date.parse)).size,1);
  const voci=date.map((quando,i)=>({id:['z','a','m'][i],quando}));
  await a.U.ctx.storage.put('r:'+g.id,voci);
  for(let i=0;i<3;i++){
    const r=await a.chiama('/api/acc/regali',{token:g.token});
    assert.equal(r.status,200);
    assert.deepEqual(r.j.regali,voci);
  }
});
