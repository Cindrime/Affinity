import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('solo conteggi, profili precedenti e codici lingua sconosciuti',async()=>{
  const a = crea(), st = a.U.ctx.storage;
  const ad = await a.giocatore('capo',{admin:true}), g = await a.giocatore('luna');
  const path = '/api/gestione/giocatori-lingua';
  for (const token of [undefined,g.token]) assert.equal((await a.chiama(path,{token})).status,403);
  assert.equal((await a.chiama('/api/acc/admin-giocatori-lingua',{token:g.token})).status,403);
  for (const id of [ad.id,g.id]) {
    const u = await st.get('u:'+id);
    delete u.lingua;
    await st.put('u:'+id,u);
  }
  for (const [i,lingua] of ['it','es','en','de','fr','pt','pt-BR','zz','constructor'].entries())
    await st.put('u:prova'+i,{lingua,nick:'privato'});
  const r = await a.chiama(path,{token:ad.token});
  assert.equal(r.status,200);
  assert.deepEqual(r.j,{it:1,es:1,en:1,de:1,fr:1,'pt-BR':2,sconosciuta:4});
});
