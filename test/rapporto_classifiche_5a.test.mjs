import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Confronto admin dopo una partita reale, differenze in entrambi i periodi senza correzione',async t=>{
  t.mock.timers.enable({apis:['Date'],now:Date.parse('2026-12-13T12:00Z')});
  const a=crea(), st=a.U.ctx.storage, path='/api/gestione/rapporto-classifiche';
  const {token}=await a.giocatore('Capo',{admin:true}), g=await a.giocatore('Luna');
  assert.equal((await a.chiama(path,{token:g.token})).status,403);
  const leggi=async()=> (await a.chiama(path,{token})).j;
  const partita=await a.chiama('/api/acc/lega-partita',{token:g.token,corpo:{risolta:true,parola:'neve',indizi:1,secondi:20}});
  assert.equal(partita.j.contata,true);
  const r=await leggi();
  assert.deepEqual(r.differenze,[]);
  assert.equal(r.meseParziale,true);
  const pw='pw:'+r.sett+':'+g.id,pm='pm:'+r.mese+':'+g.id;
  await st.put(pw,55);
  await st.put(pm,64);
  assert.deepEqual((await leggi()).differenze,[{periodo:'settimana',id:g.id,attesi:60,trovati:55}]);
  await st.put('inizio-punti5:v1','2026-11-01');
  assert.deepEqual((await leggi()).differenze[1],{periodo:'mese',id:g.id,attesi:60,trovati:64});
  assert.equal(await st.get(pw),55);
  assert.equal(await st.get(pm),64);
  await st.put('cfg:rapporto-classifiche:v1',{attivo:false});
  assert.equal((await a.chiama(path,{token})).status,404);
});
