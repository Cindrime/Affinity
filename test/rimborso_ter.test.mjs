import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {orariQualificazioni} from '../eco/qualificazioni.js';
test('Il ritiro dalla qualificazione restituisce una sola quota',async()=>{
  const a=crea(),st=a.U.ctx.storage;
  a.orologio.ora=Date.parse('2026-12-07T10:00Z');
  const g=await a.giocatore('ritiro',{monete:500,saldoServer:true});
  await st.put('cfg:eco',{scritture:true});
  await a.riservaTornei(20);
  const api=(via,corpo)=>a.chiama('/api/acc/'+via,{token:g.token,corpo});
  const [{fascia}]=orariQualificazioni(a.orologio.ora);
  const r=await api('qualificazione-iscriviti',{fascia,quota:100});
  assert.equal(r.j.saldo.monete,400);
  const esci=()=>api('torneo-esci',{id:r.j.id});
  assert.equal((await esci()).status,200);
  await esci();
  assert.equal((await st.get('eco:'+g.id)).monete,500);
});
