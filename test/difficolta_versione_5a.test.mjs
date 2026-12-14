import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {leggiContenuto} from '../eco/contenuti_versionati_5a.js';

test('Le difficoltà pubblicate restano leggibili dai due formati',async()=>{
  const nome='difficolta_analisi.json';
  const dati=JSON.parse(readFileSync(new URL('../contenuti/'+nome,import.meta.url),'utf8'));
  const leggi=d=>leggiContenuto({ASSETS:{fetch:async()=>Response.json(d)}},nome,()=>{});
  const {version,...storico}=dati;
  assert.equal(version,1);
  assert.equal(storico.versione,1);
  assert.deepEqual(await leggi(dati),dati.parole);
  assert.deepEqual(await leggi(storico),dati.parole);
  assert.equal(await leggi({...dati,versione:2}),null);
  assert.equal(await leggi({...dati,version:2}),null);
});
