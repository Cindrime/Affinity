import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Ultimi sette giorni, soli totali senza riferimenti o tipi liberi',async()=>{
  const a=crea(), {token}=await a.giocatore('capo',{admin:true}), io=await a.giocatore('luna');
  const url='/api/gestione/rapporto-monete';
  assert.equal((await a.chiama(url,{token:io.token})).status,403);
  assert.equal((await a.chiama(url,{token,corpo:{}})).status,405);
  assert.deepEqual((await a.chiama(url,{token})).j,{perFonte:{}});
  let n=0;
  const movimento=(tipo,monete,delta=0)=>a.U.ctx.storage.put('mv:privato:'+n++,
    {tipo,monete,nota:'privata',t:new Date(a.U.adesso()+delta).toISOString()});
  for(let i=0;i<501;i++) await movimento('partita',2);
  await movimento('migrazione',100);
  await movimento('regalo',50,-604800000);
  await movimento('regalo',10,-604799999);
  await movimento('regalo',70,1);
  await movimento('spesa:privato',-5);
  await movimento('privato',-9);
  assert.deepEqual((await a.chiama(url,{token})).j,{perFonte:{
    partita:{guadagnate:1002,spese:0},regalo:{guadagnate:10,spese:0},
    spesa:{guadagnate:0,spese:5},altro:{guadagnate:0,spese:9}
  }});
});
