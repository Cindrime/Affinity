import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {copertura} from '../eco/copertura_enigmi_5a.js';

test('nessun ripiego italiano contato, confine esatto e categoria scarsa',()=>{
  const indizi=['a','b','c'], trad={accettate:['test'],indizi};
  const elenco=Array.from({length:10},(_,i)=>({parola:'prova',indizi,categoria:i?'A':'B',
    lingue:{en:i?trad:null,fr:i>1?trad:null,de:trad,pt:trad,es:trad}}));
  const r=copertura(elenco);
  assert.deepEqual(r.lingue,{it:10,en:9,fr:8,es:10,de:10,'pt-BR':10});
  assert.deepEqual(r.sottoSoglia,['fr']);
  assert.deepEqual(r.categorie.B.sottoSoglia,['en','fr']);
  assert.equal(r.categorie.A.totale,9);
  assert.deepEqual(copertura([]).sottoSoglia,[]);
});

test('solo admin, categorie del catalogo e nessuna soluzione',async()=>{
  const a=crea(), ad=await a.giocatore('capo',{admin:true});
  const path='/api/gestione/copertura-enigmi';
  assert.equal((await a.chiama(path)).status,403);
  const r=await a.chiama(path,{token:ad.token});
  assert.equal(r.status,200);
  assert.ok(Object.keys(r.j.categorie).length>1);
  assert.equal(Object.values(r.j.categorie).reduce((s,c)=>s+c.totale,0),r.j.totale);
  assert.doesNotMatch(JSON.stringify(r.j),/"parola"|"indizi"/);
});
