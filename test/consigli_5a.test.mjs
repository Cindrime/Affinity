import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {INTERRUTTORI} from '../eco/interruttori.js';

test('trenta consigli senza segnaposto in sei lingue, massimo 80 caratteri',async()=>{
  const a = crea(), voce = INTERRUTTORI.find(v=>v.id==='consigli-caricamento');
  const elenco = async () => (await a.chiama('/api/consigli-caricamento')).j.consigli;
  assert.deepEqual(await elenco(),[]);
  await a.U.ctx.storage.put(voce.chiave,{[voce.campo]:true});
  const consigli = await elenco();
  assert.equal(consigli.length,30);
  for (const c of consigli) {
    assert.deepEqual(Object.keys(c),['it','en','es','fr','de','pt-BR']);
    for (const testo of Object.values(c)) {
      assert.ok(testo.trim() && testo.length<=80,testo);
      assert.doesNotMatch(testo,/[{}]|%[sd]/);
    }
  }
});
