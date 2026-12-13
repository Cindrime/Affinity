import test from "node:test";
import assert from "node:assert/strict";
import {inventario} from '../tool/interruttori_6a.mjs';
test('indice statico con fonte e senza valori segreti',()=>{
 const s=inventario();
 assert.match(s,/scritture\|false/);
 assert.match(s,/funzioni\./);
 assert.doesNotMatch(s,/AFFINITY_TOKEN/);
});
