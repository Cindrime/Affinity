import test from "node:test";
import assert from "node:assert/strict";
import {moneteDiPartita as monete,xpDiPartita as xp} from '../eco/config.js';
test('punti e monete, dominio valido e valori fuori limite',()=>{
 for(const calcola of [monete,xp]){
  for(const x of [-Infinity,-1,0,NaN,Number.MAX_VALUE,Infinity]){
    assert.equal(calcola(x,1),0);
    assert.equal(calcola(1,x),0);
  }
  for(let n=1;n<=500;n++) for(let i=1;i<=5;i++){
    const v=calcola(n,i);
    assert.ok(Number.isSafeInteger(v)&&v>=0&&v<=100);
    assert.equal(calcola(n+.9,i+.9),v);
    assert.equal(monete(n,i,1),Math.ceil(monete(n,i)/2));
  }
 }
 assert.equal(monete(2,2,1),14);
 assert.equal(xp(1,1),100);
});
