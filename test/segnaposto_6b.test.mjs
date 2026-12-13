import test from 'node:test';
import assert from 'node:assert/strict';
import {cataloghi,controlla} from '../tool/segnaposto_6b.mjs';

test('Segnaposto · nessuna divergenza oltre alla vecchia intestazione tecnica',()=>{
  const r = controlla(cataloghi());
  assert.ok(r.totale > 0);
  assert.deepEqual(r.errori.filter(x=>x.chiave !== 'Bearer {token}'),[]);
});
test('Segnaposto · accetta riordino e ripetizioni, segnala assenze e sostituzioni',()=>{
  const k = '{nome} {n}';
  assert.deepEqual(controlla({en:{[k]:'{n} {nome} {nome}'},de:{},es:{[k]:'{n} {altro}'}}).errori,
    [{lingua:'de',chiave:k},{lingua:'es',chiave:k}]);
});
