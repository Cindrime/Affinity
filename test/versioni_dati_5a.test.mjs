import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {leggiDati} from '../eco/versioni_dati.js';
import indice from '../eco/versioni_dati.json' with {type:'json'};

test('ogni catalogo server censito è leggibile e compare in tabella',()=>{
  const doc=readFileSync('docs/INDICE_JSON_5A.md','utf8');
  for(const nome of Object.keys(indice.file)){
    const dati=JSON.parse(readFileSync(nome));
    assert.ok(doc.includes('`'+nome+'`'));
    assert.equal(leggiDati(nome,dati,Array.isArray(dati)?[]:{}),dati);
  }
});
test('versione assente, inattesa o registro corrotto danno solo il ripiego e un avviso',()=>{
  const nome='apps/gioco/assets/dati/enigmi.json';
  for(const [dati,reg] of [[{},indice],[{version:2},indice],[{version:1},{}],[{version:1},null],[null,indice]]){
    const avvisi=[];
    assert.deepEqual(leggiDati(nome,dati,{},reg,(...v)=>avvisi.push(v)),{});
    assert.equal(avvisi.length,1);
    assert.equal(avvisi[0][1],nome);
  }
  assert.deepEqual(leggiDati('eco/revisione_catalogo.json',[1],[],{version:1,file:{}},()=>{}),[]);
});
