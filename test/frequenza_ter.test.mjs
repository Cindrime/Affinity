import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {creaLimite} from '../eco/limiti_5a.js';
for(const via of ['/api/eventi','/daily/scheda/it/prova/1/2']) test('Confine di minuto '+via,()=>{
  const limite=creaLimite();
  const req=new Request('https://example.test'+via);
  for(let i=0;i<60;i++) assert.equal(limite(req,58900+i),undefined);
  const resp=limite(req,59999);
  assert.equal(resp.status,429);
  assert.equal(resp.headers.get('retry-after'),'1');
  assert.equal(limite(req,60000),undefined);
});
