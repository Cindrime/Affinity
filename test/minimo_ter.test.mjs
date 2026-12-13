import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {avanza} from '../eco/utenti.js';
for(const n of [0,1,2]) test('Torneo senza rivali automatici, iscritti '+n,async()=>{
  const a=crea(),st=a.U.ctx.storage,ora=Date.UTC(2026,11,12);
  const iscritti=[];
  for(let i=0;i<n;i++) iscritti.push({id:(await a.giocatore('ospite'+i,{saldoServer:true})).id});
  const t={id:'prova',iscritti,formato:'punteggio',capienza:8,quota:100,escrow:n*100,costo:0,stato:'iscrizioni',iscrizioniFino:new Date(ora).toISOString()};
  await st.put('tr:prova',t);
  await avanza({st,ora},t.id);
  await avanza({st,ora:ora+1},t.id);
  const fine=await st.get('tr:prova');
  assert.equal(fine.stato,'annullato');
  assert.equal(fine.annullato.motivo,'iscritti insufficienti');
  assert.equal(fine.escrow,0);
  assert.equal(fine.risultato,undefined);
  for(const g of iscritti) assert.equal((await st.get('eco:'+g.id)).monete,100);
});
