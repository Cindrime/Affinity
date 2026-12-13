import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Solo conteggi dalla mezzanotte del lunedì a Roma',async t=>{
  const a=crea(),{token}=await a.giocatore('capo',{admin:true});
  const url='/api/gestione/riepilogo-settimanale';
  t.mock.timers.enable({apis:['Date'],now:Date.parse('2026-12-13T12:00Z')});
  const st=a.U.ctx.storage;
  for(const [k,v] of await st.list({prefix:'u:'})) await st.put(k,{...v,creato:'2025-01-01'});
  assert.equal((await a.chiama(url)).status,403);
  assert.equal((await a.chiama('/api/acc/admin-conteggi-settimana')).status,403);
  const leggi=async()=>(await a.chiama(url,{token})).j;
  assert.deepEqual(await leggi(),{nuoviGiocatori:0,partite:0,dailyCompletati:0,pareri:0});
  const quando='2026-12-06T23:00:00Z';
  await st.put({'u:nuovo':{creato:quando},'par:1':{quando,testo:'privato'}});
  await a.R.ctx.storage.put({'de:2026-12-07:a':{quando,risolta:true},'de:2026-12-07:b':{quando,risolta:true,sospetto:'x'},
    'e:0':{tipo:'partita',ricevuto:'2026-12-06T22:59:59Z'},'e:1':{tipo:'altro',ricevuto:quando}});
  for(let i=2;i<=252;i++) await a.R.ctx.storage.put('e:'+i,{tipo:'partita',ricevuto:quando});
  assert.deepEqual(await leggi(),{nuoviGiocatori:1,partite:251,dailyCompletati:1,pareri:1});
});
