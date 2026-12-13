import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Registro del pannello: 100 accessi, ora ed esito senza identificativi',async()=>{
  const a=crea(), path='/api/admin/accessi-admin', k='?k='+a.env.AFFINITY_TOKEN;
  assert.equal((await a.chiama(path)).status,403);
  assert.equal((await a.chiama(path+k,{corpo:{}})).status,405);
  for(let i=0;i<101;i++){
    a.U.adesso=()=>Date.UTC(2026,11,13,0,0,i);
    assert.equal((await a.chiama('/api/admin?k=falso',{intestazioni:{'cf-connecting-ip':'192.0.2.1'}})).status,403);
  }
  assert.equal((await a.chiama('/api/admin'+k)).status,200);
  const {accessi}= (await a.chiama(path+k)).j;
  assert.equal(accessi.length,100);
  assert.equal(accessi[0].riuscito,true);
  assert.equal(accessi.at(-1).ora,'2026-12-13T00:00:02.000Z');
  for(const [i,x] of accessi.entries()){
    assert.deepEqual(Object.keys(x).sort(),['ora','riuscito']);
    assert.equal(x.riuscito,i===0);
    assert.equal(new Date(x.ora).toISOString(),x.ora);
  }
});
