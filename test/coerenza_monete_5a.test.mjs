import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {rapportoMonete} from '../eco/coerenza_monete_5a.js';

test('movimenti firmati, saldo alterato, nessuna correzione, solo admin',async()=>{
  const a=crea(), st=a.U.ctx.storage, path='/api/gestione/coerenza-monete';
  const {token}=await a.giocatore('capo',{admin:true});
  const utente=await a.giocatore('normale');
  assert.equal((await a.chiama(path,{token:utente.token})).status,403);
  await st.put('eco:prova',{monete:58,seq:101});
  for(let n=1;n<=101;n++) await st.put('mv:prova:'+String(n).padStart(12,'0'),{
    n,monete:n===101?-45:1,saldoDopo:n===101?55:n,nota:'privata'});
  const prima=await st.get('eco:prova');
  const r=await a.chiama(path,{token});
  assert.equal(r.status,200);
  assert.deepEqual(r.j.differenze,[{id:'prova',saldo:58,somma:55,differenza:3,anomalia:false}]);
  assert.deepEqual(await st.get('eco:prova'),prima);
  await st.put('eco:prova',{monete:55,seq:101});
  assert.deepEqual((await a.chiama(path,{token})).j.differenze,[]);
  await st.put('cfg:coerenza-monete:v1',{attivo:false});
  assert.equal((await a.chiama(path,{token})).status,404);
});

test('seconda pagina e movimento assente',async()=>{
  const st=crea().U.ctx.storage;
  for(let i=0;i<51;i++) await st.put('eco:'+i,{monete:0,seq:1});
  const prima=await (await rapportoMonete(st)).json();
  const ultima=await (await rapportoMonete(st,prima.dopo)).json();
  assert.equal(prima.conti,50);
  assert.equal(ultima.conti,1);
  assert.equal(ultima.dopo,null);
  assert.equal(ultima.differenze[0].anomalia,true);
  assert.equal(new Set([...prima.differenze,...ultima.differenze].map(d=>d.id)).size,51);
});
