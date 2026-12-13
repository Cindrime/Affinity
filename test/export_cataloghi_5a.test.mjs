import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {esportaCataloghi} from '../eco/export_cataloghi_5a.js';
import {perId} from '../eco/interruttori.js';

test('Solo admin, tredici cataloghi di base e nessun export incompleto',async()=>{
  const a=crea(), path='/api/gestione/export-cataloghi', st=a.U.ctx.storage;
  const {token}=await a.giocatore('Capo',{admin:true}), g=await a.giocatore('Luna');
  assert.equal((await a.chiama(path,{token:g.token})).status,403);
  assert.equal((await a.chiama(path,{token,corpo:{}})).status,405);
  await st.put('annuncio:v1',{testi:{it:'privato'}});
  const r=await a.chiama(path,{token});
  assert.equal(r.status,200);
  assert.equal(r.j.version,1);
  assert.equal(r.j.data,new Date(a.orologio.ora).toISOString());
  assert.equal(Object.keys(r.j.cataloghi).length,13);
  assert.ok(Object.values(r.j.cataloghi).every(d=>d.version===1));
  assert.doesNotMatch(JSON.stringify(r.j),/privato/);
  const registro=new Map(perId);
  registro.delete('allarme-errori');
  const assente=esportaCataloghi(a.orologio.ora,registro);
  assert.equal(assente.status,503);
  assert.equal((await assente.json()).nome,'allarme-errori');
  await st.put('cfg:export-cataloghi:v1',{attivo:false});
  assert.equal((await a.chiama(path,{token})).status,404);
});
