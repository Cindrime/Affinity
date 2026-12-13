import test from 'node:test';
import assert from 'node:assert/strict';
import {elenco} from '../tool/interruttori_6b.mjs';
test('Regole · riferimenti e valori iniziali',()=>{
  const {interruttori}=elenco();
  const valori=new Map(interruttori.map(x=>[x.nome,x.valore]));
  assert.equal(valori.size,interruttori.length);
  for(const x of interruttori) assert.ok(x.riga>0 && x.dove && x.file);
  for(const k of ['guadagni','interstiziali','scritture','pausaCasi','bozzeAutomatiche','avvisoSerale'])
    assert.equal(valori.get(k),false,k);
  for(const k of ['video','funzioni.detective','pubblicaDaSola','App Store']) assert.equal(valori.get(k),true,k);
  assert.equal(valori.get('SURREXI.chat'),'spenta');
});
