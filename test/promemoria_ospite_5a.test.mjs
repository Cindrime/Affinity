import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import base from '../eco/promemoria_ospite_5a.json' with {type:'json'};
import {suggerimento} from '../eco/promemoria_ospite_5a.js';
import {INTERRUTTORI} from '../eco/interruttori.js';

test('promemoria solo per ospiti alla soglia esatta', async () => {
  const a = crea(), n = base.soglia;
  const voce = INTERRUTTORI.find(v => v.id === 'promemoria-ospite');
  const leggi = (i,token) => a.chiama('/api/promemoria-ospite?partite='+i,{token});
  assert.equal(voce.predefinito,false);
  assert.equal(base.attivo,false);
  assert.deepEqual((await leggi(n)).j,{promemoria:null});
  await a.U.ctx.storage.put(voce.chiave,{[voce.campo]:true});
  for (const i of [0,n-1,n+1]) assert.deepEqual((await leggi(i)).j,{promemoria:null});
  for (const i of [-1,'',1.5,'NaN']) assert.equal((await leggi(i)).status,400);
  assert.deepEqual((await leggi(n,'sessione')).j,{promemoria:null});
  const r = await leggi(n);
  assert.equal(r.status,200);
  assert.deepEqual(Object.keys(r.j.promemoria),['it','en','es','fr','de','pt-BR']);
  for (const s of Object.values(r.j.promemoria)) assert.ok(s.trim());
  assert.equal(suggerimento({...base,attivo:true,version:2},n),null);
  assert.equal(suggerimento({...base,attivo:true,soglia:0},0),null);
});
