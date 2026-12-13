import {test} from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {destinatari} from '../eco/preferenze_5a.js';

test('Profili precedenti, preferenze per account e più dispositivi',async()=>{
  const a=crea(), st=a.U.ctx.storage, io=await a.giocatore('orione'), altro=await a.giocatore('sole');
  const url='/api/acc/preferenze-notifiche';
  const richiesta=(corpo,token=io.token)=>a.chiama(url,{token,corpo});
  const base={daily:true,tornei:true,amici:true};
  assert.equal((await a.chiama(url)).status,401);
  assert.deepEqual((await richiesta()).j,base);
  assert.equal((await richiesta({id:altro.id,daily:false})).status,400);
  assert.equal((await richiesta({daily:0})).status,400);
  await richiesta({daily:false});
  assert.deepEqual((await richiesta({amici:false})).j,{daily:false,amici:false,tornei:true});
  assert.deepEqual((await richiesta(undefined,altro.token)).j,base);
  await st.put({'pt:a':{id:io.id},'pt:b':{id:io.id},'pt:c':{id:altro.id}});
  for(const tipo of ['daily','amici']) assert.deepEqual((await destinatari(st,tipo)).map(([k])=>k),['pt:c']);
  assert.equal((await destinatari(st,'torneo')).length,3);
  await richiesta({tornei:false});
  assert.equal((await destinatari(st,'torneo')).length,1);
  assert.equal((await destinatari(st,'detective')).length,3);
});
