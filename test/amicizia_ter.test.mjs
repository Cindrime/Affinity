import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
test('Auto-richiesta, incrocio, ripetizione e rimozione',async()=>{
  const a=crea(),x=await a.giocatore('luce'),y=await a.giocatore('ombre');
  const aggiungi=(g,h)=>a.chiama('/api/acc/amico-aggiungi',{token:g.token,corpo:{codice:h.nick}});
  assert.equal((await aggiungi(x,x)).status,400);
  const esiti=await Promise.all([aggiungi(x,y),aggiungi(y,x)]);
  assert.deepEqual(esiti.map(r=>r.status),[200,200]);
  assert.equal((await aggiungi(x,y)).status,200);
  const lista=async g=>(await a.chiama('/api/acc/amici',{token:g.token})).j.amici.map(u=>u.nick);
  assert.deepEqual(await lista(x),[y.nick]);
  assert.deepEqual(await lista(y),[x.nick]);
  assert.equal((await a.chiama('/api/acc/amico-togli',{token:y.token,corpo:{nick:x.nick}})).status,200);
  for(const g of [x,y]) assert.deepEqual(await lista(g),[]);
});
