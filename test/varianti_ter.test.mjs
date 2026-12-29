import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {rispostaEsatta} from '../eco/percorsi.js';
const casi={it:'papà',en:'café',es:'árbol',fr:'été',de:'Brücke',pt:'ação'};
for(const [lingua,parola] of Object.entries(casi)) test('Varianti '+lingua,()=>{
  const prova=(a,b)=>rispostaEsatta([a],b,lingua);
  assert.ok(prova(parola,parola.toUpperCase()));
  assert.ok(prova(parola,parola.normalize('NFD')));
  assert.equal(prova(parola,parola.normalize('NFD').replace(/\p{M}/gu,'')),lingua!=='it');
  assert.ok(prova("a'b","a’b"));
  // 29/12/2026: spazi e trattini delle parole composte non contano più («self-service» = «self service» = «selfservice»)
  assert.equal(prova('a-b','a b'),true);
  assert.equal(prova('a-b','ab'),true);
  assert.equal(prova('a-b','a c'),false);
  if(lingua==='de')assert.ok(prova('Straße','Strasse'));
});
