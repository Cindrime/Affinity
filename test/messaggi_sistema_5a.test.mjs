import test from 'node:test';
import assert from 'node:assert/strict';
import dati from '../eco/messaggi_sistema_5a.json' with {type:'json'};

test('Tre messaggi di sistema in sei lingue, al massimo 90 caratteri',()=>{
  assert.equal(dati.version,1);
  const lingue=['de','en','es','fr','it','pt-BR'];
  for(const id of ['benvenuto','bentornato','fineSerie']){
    assert.deepEqual(Object.keys(dati[id]).sort(),lingue);
    for(const l of lingue){
      const testo=dati[id][l];
      assert.equal(testo.trim(),testo);
      assert.ok(testo.length && [...testo].length<=90,id+' '+l);
      assert.doesNotMatch(testo,/[\r\n<>]/);
      assert.ok(testo.includes(id==='benvenuto'?'Allusive':'Daily'));
    }
  }
});
