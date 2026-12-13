import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {contaEventi,riepilogo} from '../eco/imbuto.js';
import dati from '../docs/ESEMPI_6B.json' with {type:'json'};

test('Esempi · un arrivo, una vittoria e un ritorno, regole spente',async()=>{
  const st=crea().R.ctx.storage;
  const ora=Date.parse('2026-12-03T12:00Z');
  await contaEventi(st,dati.imbuto,ora);
  assert.deepEqual((await riepilogo(st,30,ora)).totale,{inst:1,gioc:1,trov:1,g2:1,g7:0,web:0});
  assert.equal(dati.badge.attivo,false);
  assert.equal(dati.badge.catalogo.obiettivi[0].soglia,new Set(dati.badge.esiti.map(e=>e.giorno)).size);
  for(const v of Object.values(dati.regole)) assert.notEqual(v,true);
});
