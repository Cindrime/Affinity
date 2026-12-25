import test from 'node:test';
import assert from 'node:assert/strict';
import worker from '../eco/worker_avventure.js';
import {crea} from './ambiente.mjs';
import {PROVE_DAL,PROVE_AL} from '../eco/imbuto.js';

test('CSV admin limitato a date e conteggi giornalieri',async()=>{
  const a=crea(), capo=await a.giocatore('capo',{admin:true}), io=await a.giocatore('sole');
  const csv=token=>worker.fetch(new Request('https://affinity.test/api/gestione/imbuto.csv',
    {headers:{authorization:'Bearer '+token}}),a.env,{waitUntil(){}});
  assert.equal((await csv(io.token)).status,403);
  // un giorno fuori dai web nascosti del 15–18/12/2026
  const oggi=[10,15].map(n=>new Date(Date.now()-n*864e5).toISOString().slice(0,10)).find(g=>g<PROVE_DAL||g>PROVE_AL);
  await a.R.ctx.storage.put('imb:'+oggi,{app:{inst:3,gioc:2,trov:1,nick:'privato'},web:{inst:1}});
  const r=await csv(capo.token);
  assert.equal(r.status,200);
  assert.match(r.headers.get('content-type'),/^text\/csv/);
  assert.equal(await r.text(),'giorno,inst,gioc,trov,g2,g7,web,introV,introS,introX\r\n'+oggi+',4,2,1,0,0,1,0,0,0\r\n');
});
