import test from 'node:test';
import assert from 'node:assert/strict';
import {crea,storage} from './ambiente.mjs';
import {Aspetto} from '../eco/aspetto.js';
import {valori} from '../eco/nuovi.js';
import base from '../eco/eventi_5a.json' with {type:'json'};
test('ripristino circoscritto alla sezione scelta, eventi salvati e protezione admin',async()=>{
  const archivio=new Aspetto({storage:storage()},{});
  const a=crea({ASPETTO:{idFromName:()=>1,get:()=>archivio}}), st=a.U.ctx.storage;
  const path='/api/admin/ripristino-regole', k='?k='+a.env.AFFINITY_TOKEN;
  const post=async(sezione,origin='https://x')=>(await a.U.fetch(new Request('https://x'+path+k,{
    method:'POST',headers:{origin},body:new URLSearchParams({sezione})}))).status;
  assert.equal((await a.chiama(path)).status,403);
  assert.equal(await post('badge','https://altro.test'),403);
  assert.equal(await post('u:1'),400);
  const extra={...base.eventi[0],id:'prova',attivo:true};
  await st.put('eventi:v1',{...base,attivo:true,eventi:[extra]});
  for(const [id,key] of Object.entries({badge:'config:badge6',sfida:'config:sfida-diretta',fasce:'cfg:fasce:v1',
    bentornato:'cfg:bentornato',limiti:'cfg:limiti-scritture',parola:'cfg:parola-settimana'})){
    await st.put(key,{attivo:true,version:1});
    assert.equal(await post(id),303);
    assert.equal(await st.get(key),undefined);
    assert.equal((await st.get('eventi:v1')).attivo,true);
  }
  assert.equal(await post('eventi'),303);
  assert.deepEqual(await st.get('eventi:v1'),{...base,eventi:[{...extra,attivo:false}]});
  await archivio.fetch(new Request('https://x/regole-nuovi',{method:'POST',
    body:JSON.stringify({version:1,campi:{'serie.minima':20}})}));
  assert.equal(await post('nuovi'),303);
  assert.deepEqual((await a.chiama('/api/admin/nuovi'+k+'&json')).j.campi,valori());
});
