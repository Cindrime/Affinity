import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import worker from '../eco/worker_avventure.js';

test('rotte recenti con schema comune, nessun riflesso del token e moduli malformati',async()=>{
  const a=crea({ASPETTO:{get:()=>({}),idFromName:()=>1}});
  for(const path of ['eventi','badge','sfida-diretta','nuovi']){
    const url='/api/admin/'+path;
    const negato=await a.chiama(url);
    assert.deepEqual(negato,{status:403,j:{errore:'accesso_negato'}});
    const r=await worker.fetch(new Request('https://x'+url+'?k='+a.env.AFFINITY_TOKEN,{
      method:'POST',headers:{origin:'https://x'},body:'privato'}),a.env,{waitUntil(){}});
    assert.equal(r.status,400);
    assert.deepEqual(await r.json(),{errore:'dati_non_validi'});
  }
  assert.deepEqual(await a.chiama('/api/eventi',{corpo:{}}),{status:405,j:{errore:'metodo_non_consentito'}});
  assert.equal((await a.chiama('/api/eventi')).status,200);
  assert.equal((await a.chiama('/api/acc/io')).j.errore,'Sessione scaduta: accedi di nuovo.');
});
