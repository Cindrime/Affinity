import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {controllaCorpo} from '../eco/dimensione_corpo.js';
import cfg from '../eco/dimensione_corpo.json' with {type:'json'};

test('Conteggio dei byte effettivi senza lunghezza e con lunghezza inesatta',async()=>{
  for(const body of ['abc','èè','èèa']){
    for(const headers of [{},{'content-length':'1'}]){
      const req=new Request('https://x/api/acc/profilo',{method:'POST',headers,body});
      const r=await controllaCorpo(req,{version:1,massimoByte:4});
      if(body==='èèa') assert.equal(r.status,413);
      else {
        assert.equal(r,undefined);
        assert.equal(await req.text(),body);
      }
    }
  }
});

test('Soglia configurata prima della lettura JSON sul server',async()=>{
  const a=crea();
  for(const delta of [-1,0,1]){
    const r=await a.chiama('/api/acc/io',{corpo:'x'.repeat(cfg.massimoByte-2+delta)});
    assert.equal(r.status,delta>0?413:401);
    if(delta>0) assert.deepEqual(r.j,{errore:'corpo_troppo_grande'});
  }
});
