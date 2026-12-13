import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {scegliFrase} from '../eco/frase_giorno_5a.js';
import base from '../eco/frase_giorno_5a.json' with {type:'json'};
test('sessanta frasi diverse per lingua anche al cambio ora',()=>{
  assert.equal(base.frasi.length,60);
  for(const lingua of ['it','en','es','fr','de','pt-BR']){
    const viste=new Set();
    for(let i=0;i<60;i++){
      const ora=Date.UTC(2026,2,1+i,12);
      const r=scegliFrase(ora,lingua);
      assert.deepEqual(r,scegliFrase(ora+3600000,lingua));
      assert.equal(r.lingua,lingua);
      assert.ok(r.frase.trim() && [...r.frase].length<=80);
      assert.doesNotMatch(r.frase,/[{}%]/);
      viste.add(r.frase);
    }
    assert.equal(viste.size,60);
  }
});
test('rotta pubblica e interruttore',async()=>{
  const a=crea(), path='/api/frase-del-giorno?lingua=pt';
  a.orologio.ora=Date.parse('2026-03-29T22:00:00Z');
  const r=await a.chiama(path);
  assert.equal(r.j.giorno,'2026-03-30');
  assert.equal(r.j.lingua,'pt-BR');
  assert.equal((await a.chiama(path,{corpo:{}})).status,405);
  await a.U.ctx.storage.put('cfg:frase-giorno:v1',{attivo:false});
  assert.equal((await a.chiama(path)).status,404);
});
