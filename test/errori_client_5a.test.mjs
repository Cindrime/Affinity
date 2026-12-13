import {test} from 'node:test';
import assert from 'node:assert/strict';
import catalogo from '../eco/errori_client_5a.json' with {type:'json'};

test('Rete e server: sei lingue, massimo 80 caratteri e nessun codice tecnico',()=>{
  assert.equal(catalogo.version,1);
  for(const tipo of ['rete','server']){
    assert.deepEqual(Object.keys(catalogo[tipo]).sort(),['de','en','es','fr','it','pt-BR']);
    for(const testo of Object.values(catalogo[tipo])){
      assert.equal(testo,testo.trim());
      assert.ok([...testo].length>0 && [...testo].length<=80);
      assert.doesNotMatch(testo,/[\r\n<>]|HTTP|\d{3}/);
    }
  }
});
