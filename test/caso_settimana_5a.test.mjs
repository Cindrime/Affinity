import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import base from '../eco/caso_settimana_5a.json' with {type:'json'};
import {sceltaSettimanale} from '../eco/caso_settimana_5a.js';
import {INTERRUTTORI} from '../eco/interruttori.js';

test('solo casi approvati, lunedì a Roma in inverno ed estate, nessuna soluzione',async()=>{
  const a = crea(), v = INTERRUTTORI.find(x=>x.id==='caso-settimana');
  const leggi = async () => (await a.chiama('/api/caso-settimana')).j;
  a.orologio.ora = Date.parse('2026-12-13T22:59:59Z');
  for (const [i,titoli] of base.ciclo.entries()) {
    assert.deepEqual(Object.keys(titoli),['it','en','es','fr','de','pt-BR']);
    await a.R.ctx.storage.put('gc:'+i,{id:'caso-'+(i+1),titolo:titoli.it,soluzione:'segreto',stato:i?'nuovo':'ok'});
  }
  assert.deepEqual(await leggi(),{caso:null});
  await a.U.ctx.storage.put(v.chiave,{[v.campo]:true});
  assert.deepEqual(await leggi(),{caso:{id:'caso-1',titoli:base.ciclo[0]}});
  a.orologio.ora += 1000;
  assert.deepEqual(await leggi(),{caso:null});
  await a.R.ctx.storage.put('gc:1',{id:'caso-2',titolo:base.ciclo[1].it,stato:'ok'});
  assert.deepEqual(await leggi(),{caso:{id:'caso-2',titoli:base.ciclo[1]}});
  const estate = Date.parse('2027-03-28T22:00Z');
  assert.notEqual(sceltaSettimanale(estate-1),sceltaSettimanale(estate));
});
