import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Differenze in entrambe le direzioni, nessuna correzione',async()=>{
  const a=crea(), path='/api/gestione/rapporto-badge', st=a.U.ctx.storage;
  const {token}=await a.giocatore('Capo',{admin:true}), g=await a.giocatore('Luna');
  assert.equal((await a.chiama(path,{token:g.token})).status,403);
  const k='badge6:'+g.id;
  await st.put(k,{partyVinte:25,inviati:['badge_party_oro']});
  await st.put('r:'+g.id,[{oggetto:'badge_party_bronzo'}]);
  const keys=[k,'d:'+g.id,'r:'+g.id], prima=await st.get(keys);
  const r=await a.chiama(path,{token});
  assert.equal(r.status,200);
  assert.deepEqual(r.j.differenze,[{id:g.id,mancanti:['badge_party_argento'],senzaRequisiti:['badge_party_oro']}]);
  assert.deepEqual(await st.get(keys),prima);
  await st.put('cfg:rapporto-badge:v1',{attivo:false});
  assert.equal((await a.chiama(path,{token})).status,404);
});
