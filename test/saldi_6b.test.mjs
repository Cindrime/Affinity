import test from 'node:test';
import assert from 'node:assert/strict';
import {moneteDiPartita,xpDiPartita,MONETE_MAX} from '../eco/config.js';
import {muovi} from '../eco/ledger.js';
import {crea} from './ambiente.mjs';

test('Punti e monete · limiti e arrotondamento del premio dimezzato',()=>{
  for(const x of [-1,0,501,Infinity,NaN,Number.MAX_VALUE]){
    assert.equal(moneteDiPartita(x,1),0);
    assert.equal(xpDiPartita(1,x),0);
  }
  for(let n=1;n<=500;n++) for(let i=1;i<=5;i++){
    const m=moneteDiPartita(n,i),x=xpDiPartita(n,i);
    assert.ok(Number.isSafeInteger(x)&&x>=30&&x<=100);
    assert.ok(Number.isSafeInteger(m)&&m>=20&&m<=32);
    assert.equal(moneteDiPartita(n,i,1),Math.ceil(m/2));
    assert.equal(moneteDiPartita(n+0.9,i+0.9),m);
  }
  assert.equal(moneteDiPartita(2,2,1),14);
});

test('Saldo · una spesa eccessiva è respinta e le monete non superano il tetto',async()=>{
  const a=crea(),g=await a.giocatore('saldo',{monete:10,saldoServer:true});
  const movimento=(chiave,monete)=>muovi(a.U.ctx.storage,g.id,{chiave,monete,xp:-20},a.orologio.ora);
  assert.equal((await movimento('spesa',-11)).codice,'saldo');
  const r=await movimento('premio',Number.MAX_SAFE_INTEGER);
  assert.equal(r.eco.monete,MONETE_MAX);
  assert.equal(r.eco.xp,0);
});
