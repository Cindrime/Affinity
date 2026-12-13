import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {INTERRUTTORI} from '../eco/interruttori.js';

test('novità spente, cinque versioni, filtro esatto e versione sconosciuta',async()=>{
  const a = crea(), v = INTERRUTTORI.find(x=>x.id==='novita-app');
  const leggi = async (q='') => (await a.chiama('/api/novita'+q)).j.novita;
  assert.equal(v.predefinito,false);
  assert.deepEqual(await leggi(),[]);
  await a.U.ctx.storage.put(v.chiave,{[v.campo]:true});
  const elenco = await leggi();
  assert.equal(elenco.length,5);
  for (const n of elenco) {
    assert.deepEqual(Object.keys(n.testi),['it','en','es','fr','de','pt-BR']);
    for (const t of Object.values(n.testi)) assert.ok(t.trim());
  }
  assert.deepEqual(await leggi('?versione=1.26.2'),[elenco[0]]);
  assert.deepEqual(await leggi('?versione=99.0.0'),[]);
});
