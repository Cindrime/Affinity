import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Soglie del pannello indipendenti per rotta, giocatore e IP',async()=>{
  const a=crea(), uno=await a.giocatore('Primo'), due=await a.giocatore('Secondo');
  const origin='https://affinity.test', url=origin+'/api/admin/velocita-rotte?k='+a.env.AFFINITY_TOKEN;
  const configura=(ip)=>a.U.fetch(new Request(url,{method:'POST',headers:{origin},
    body:new URLSearchParams({rotta:'regali-ok',giocatore:'2',ip})}));
  assert.equal((await configura('0')).status,400);
  assert.equal((await configura('3')).status,303);
  const invia=async(g,ip='192.0.2.1',p='regali-ok')=>(await a.chiama('/api/acc/'+p,
    {token:g.token,corpo:{ids:[]},intestazioni:{'cf-connecting-ip':ip}})).status;
  assert.equal(await invia(uno),200);
  assert.equal(await invia(uno),200);
  assert.equal(await invia(uno,'192.0.2.2'),429);
  assert.equal(await invia(due),200);
  assert.equal(await invia(due),429);
  assert.equal(await invia(due,'192.0.2.2'),200);
  for(let i=0;i<5;i++) assert.equal(await invia(uno,undefined,'io'),200);
  a.orologio.ora+=60000;
  assert.equal(await invia(uno),200);
});
