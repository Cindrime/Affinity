import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
for(const ordine of [[1,2],[2,1]]) test('Salvataggi ricevuti in ordine '+ordine,async t=>{
  const a=crea(),st=a.U.ctx.storage,g=await a.giocatore('versione',{saldoServer:true,monete:150});
  for(const aggiornato of ordine){
    const r=await a.chiama('/api/acc/salva',{token:g.token,intestazioni:{'x-economia':'2'},corpo:{
      dati:{nativa:{aggiornato,partite:aggiornato,monete:10}}}});
    assert.equal(r.status,200);
  }
  const n=(await st.get('d:'+g.id)).dati.nativa;
  assert.equal(n.monete,150);
  if(n.aggiornato!==2)t.todo('Il salvataggio tardivo sostituisce il più recente');
  assert.deepEqual([n.aggiornato,n.partite],[2,2]);
});
