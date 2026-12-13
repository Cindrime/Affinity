import {test} from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Domenica 31 maggio: il mese cambia a Roma e la settimana in UTC, anche con cache calda',async t=>{
  const roma=Date.parse('2026-05-31T22:00Z'), utc=Date.parse('2026-06-01T00:00Z');
  t.mock.timers.enable({apis:['Date'],now:roma-1});
  const a=crea(), st=a.U.ctx.storage, {id,token}=await a.giocatore('orione');
  const mese='pm:2026-05:'+id, settimana='pw:2026-22:'+id;
  await st.put(mese,80);
  await st.put(settimana,33);
  await st.put('lg:2026-22:A',{div:0,membri:{[id]:{p:33}}});
  const leggi=async tipo=>{
    const r=await a.chiama('/api/acc/classifica',{token,corpo:{tipo}});
    assert.equal(r.status,200);
    return r.j.mia?.valore ?? 0;
  };
  assert.equal(await leggi('mese'),80);
  t.mock.timers.setTime(roma);
  assert.equal(await leggi('mese'),0);
  await a.U.chiudiStagione();
  await a.U.chiudiStagione();
  t.mock.timers.setTime(utc-1);
  assert.equal(await leggi('settimana'),33);
  t.mock.timers.setTime(utc);
  assert.equal(await leggi('settimana'),0);
  await a.U.chiudiLeghe();
  await a.U.chiudiLeghe();
  assert.equal(await st.get(mese),80);
  assert.equal(await st.get(settimana),33);
  assert.deepEqual((await st.get('r:'+id)).map(r=>r.oggetto).filter(Boolean),['stagione_campione','coppa_lega_oro']);
});
