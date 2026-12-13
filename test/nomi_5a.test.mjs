import test from "node:test";
import assert from "node:assert/strict";
import {mancanti,catalogo} from "../tool/nomi_5a.mjs";
test("nomi vuoti, lingua brasiliana e catalogo del telefono",()=>{
  assert.deepEqual(mancanti({nome:{it:"A",en:"B",es:"C",fr:"D",de:" ",pt:"F"}}),["de","pt-BR"]);
  assert.deepEqual(mancanti({nome:"Cartografo astrale"}),[]);
  assert.equal(mancanti({}).length,6);
  assert.equal(catalogo().find(x=>x.id==="t8").nome,"Voce dell\x27oracolo");
  assert.ok(catalogo().some(x=>x.id==="t30"));
});
