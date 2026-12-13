import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {consentito,filtraOrario} from '../eco/silenzio.js';

test('Cinque fusi, limiti locali e ora legale',()=>{
  for(const [fuso,scarto] of [['Pacific/Honolulu',-600],['America/New_York',-300],['Europe/Rome',60],
    ['Asia/Kathmandu',345],['Pacific/Kiritimati',840]]){
    const inizio=Date.UTC(2026,11,13,8)-scarto*60000;
    for(const [delta,ok] of [[-1,false],[0,true],[14*3600000-1,true],[14*3600000,false]])
      assert.equal(consentito(fuso,inizio+delta),ok,fuso);
  }
  assert.equal(consentito('Europe/Rome',Date.parse('2026-07-01T06:00Z')),true);
});
test('Vecchi dispositivi inclusi di default, esclusi senza fuso solo a regola attiva',async()=>{
  const a=crea(),st=a.U.ctx.storage,{token}=await a.giocatore('sole');
  const r=await a.chiama('/api/acc/push-token',{token,corpo:{token:'a'.repeat(64),fuso:'Europe/Rome'}});
  assert.equal(r.status,200);
  const telefoni=[...await st.list({prefix:'pt:'}),['vecchio',{}],['ignoto',{fuso:'??'}]];
  const ora=Date.parse('2026-12-13T19:50Z');
  assert.equal((await filtraOrario(st,telefoni,ora)).length,3);
  await st.put('cfg:silenzio',{version:1,attivo:true});
  assert.equal((await filtraOrario(st,telefoni,ora)).length,1);
  assert.equal((await filtraOrario(st,telefoni,ora+7200000)).length,0);
});
