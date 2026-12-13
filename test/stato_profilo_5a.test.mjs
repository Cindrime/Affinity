import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {INTERRUTTORI} from '../eco/interruttori.js';

test('frasi profilo, ID facoltativo, controllo e rimozione',async()=>{
  const a=crea(), g=await a.giocatore('luna'), altro=await a.giocatore('sole');
  const api=(via,corpo,token=g.token)=>a.chiama('/api/acc/'+via,{token,corpo});
  const pubblico=async()=> (await api('profilo-pubblico',{nick:g.nick},altro.token)).j;
  const v=INTERRUTTORI.find(x=>x.id==='stato-profilo');
  const attiva=attivo=>a.U.ctx.storage.put(v.chiave,{[v.campo]:attivo});
  assert.deepEqual((await api('stati-profilo')).j.frasi,{});
  await attiva(true);
  assert.ok(!('statoId' in await pubblico()));
  const frasi=(await api('stati-profilo')).j.frasi;
  assert.equal(Object.keys(frasi).length,20);
  for(const f of Object.values(frasi)) {
    assert.deepEqual(Object.keys(f),['it','en','es','fr','de','pt-BR']);
    assert.ok(Object.values(f).every(t=>t.trim()));
  }
  assert.equal((await api('profilo',{statoId:'pausa'})).j.profilo.statoId,'pausa');
  for(const statoId of ['constructor','inesistente',[]]) assert.equal((await api('profilo',{statoId})).status,400);
  assert.equal((await api('io')).j.profilo.statoId,'pausa');
  assert.equal((await pubblico()).statoId,'pausa');
  await attiva(false);
  assert.ok(!('statoId' in await pubblico()));
  await attiva(true);
  assert.equal((await api('profilo',{statoId:null})).status,200);
  assert.ok(!('statoId' in await pubblico()));
});
