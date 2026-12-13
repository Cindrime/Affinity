import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import schema from '../eco/interruttori_pubblici.json' with {type:'json'};

test('solo chiavi pubbliche, ordinate e attive, senza dati amministrativi',async()=>{
  const regole=Object.fromEntries(schema.funzioni.map(k=>[k,{valore:false}]));
  Object.assign(regole,{'funzioni.privata':{valore:true},'funzioni.detective':{valore:true,chi:'privato'},
    'funzioni.lampo':{valore:false,al:'2026-12-05T10:00:00Z'}});
  const a=crea({ASPETTO:{idFromName:()=>1,get:()=>({fetch:async()=>Response.json({regole})})}});
  await a.U.ctx.storage.put({'cfg:eco':{scritture:true},'cfg:pagamenti':{attivi:true,sandbox:true},
    'config:badge6':{attivo:true,version:1},'eventi:v1':{versione:1,attivo:true,eventi:['privato']},
    'cfg:fasce:v1':{versione:2,attivo:true},'config:sfida-diretta':{version:1,attivo:false}});
  const path='/api/interruttori';
  assert.deepEqual((await a.chiama(path)).j,{version:1,attivi:['eventi','funzioni.detective','funzioni.lampo']});
  assert.equal((await a.chiama(path,{corpo:{}})).status,405);
  assert.equal((await crea().chiama(path)).status,503);
});
