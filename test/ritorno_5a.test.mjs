import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {contaEventi} from '../eco/imbuto.js';
import {ritornoGiocatori} from '../eco/ritorno_5a.js';

test('giorni esatti, duplicati, dati precedenti e coorti ancora aperte', async()=>{
  const a=crea(), st=a.R.ctx.storage;
  const ora=Date.parse('2026-12-13T11:00Z');
  const visita=(id,giorno)=>({tipo:'avvio',primo:giorno===0,dispositivo:'tel-aaaaaaaaaa'+id,
    quando:new Date(ora+(giorno-40)*86400000).toISOString()});
  await st.put('imb:2025-01-01',{app:{inst:100,g7:90}});
  await contaEventi(st,[0,1,2,3].map(id=>visita(id,0)),ora);
  const eventi=[visita(0,1),visita(1,1),visita(0,7),visita(1,8),visita(2,30)];
  await contaEventi(st,eventi,ora);
  await contaEventi(st,eventi,ora);
  await st.put('imb:2026-12-12',{app:{baseRitorni:100}});
  assert.deepEqual(await ritornoGiocatori(st,ora),[
    {giorni:1,installazioni:4,ritorni:2,percentuale:50},
    {giorni:7,installazioni:4,ritorni:1,percentuale:25},
    {giorni:30,installazioni:4,ritorni:1,percentuale:25}
  ]);
});
test('rotta solo admin e percentuali non disponibili senza dati',async()=>{
  const a=crea(), admin=await a.giocatore('capo',{admin:true});
  const path='/api/gestione/ritorno-giocatori';
  assert.equal((await a.chiama(path)).status,403);
  const r=await a.chiama(path,{token:admin.token});
  assert.equal(r.status,200);
  assert.deepEqual(r.j,[1,7,30].map(giorni=>({giorni,installazioni:0,ritorni:0,percentuale:null})));
});
