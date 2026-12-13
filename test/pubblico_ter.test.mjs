import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
test('Vista pubblica tra due giocatori sintetici',async()=>{
  const a=crea(),st=a.U.ctx.storage,g=await a.giocatore('visibile'),h=await a.giocatore('lettore');
  await st.put('u:'+g.id,{...await st.get('u:'+g.id),impronta:'solo-interno',token:g.token});
  const r=await a.chiama('/api/acc/profilo-pubblico',{token:h.token,corpo:{nick:g.nick}});
  assert.equal(r.status,200);
  assert.equal(r.j.nick,g.nick);
  const campi='nick livello elo settimana mese duello gradoIndice ritratto cornice titolo partite vittorie serie club amico io ultimo da'.split(' ');
  assert.deepEqual(Object.keys(r.j).sort(),campi.sort());
  for(const s of ['solo-interno',g.token,g.id,'visibile@prova.it']) assert.ok(!JSON.stringify(r.j).includes(s));
});
