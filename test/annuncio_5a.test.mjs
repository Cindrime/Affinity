import test from 'node:test';
import assert from 'node:assert/strict';
import worker from '../eco/worker_avventure.js';
import {crea} from './ambiente.mjs';
import base from '../eco/annuncio_5a.json' with {type:'json'};
import {INTERRUTTORI} from '../eco/interruttori.js';

test('annuncio Home, pannello protetto, sei lingue e intervallo italiano inclusivo', async () => {
  const a = crea(), origin = 'https://affinity.test';
  const url = origin+'/api/admin/annuncio?k='+a.env.AFFINITY_TOKEN;
  const leggi = async () => (await a.chiama('/api/annuncio')).j;
  const invia = (dati,o=origin) => worker.fetch(new Request(url,{
    method:'POST',headers:{origin:o},body:new URLSearchParams(dati)
  }),a.env,{});
  const dati = {...base.testi, dal:'2026-12-05', al:'2026-12-06'};
  const voce = INTERRUTTORI.find(v => v.id === 'annuncio-giorno');
  assert.equal(voce.predefinito,false);
  assert.equal(base.attivo,false);
  assert.deepEqual(Object.keys(base.testi),['it','en','es','fr','de','pt-BR']);
  assert.equal((await a.chiama('/api/admin/annuncio')).status,403);
  assert.equal((await invia(dati,'https://altro.test')).status,403);
  for (const diff of [{it:' '},{fr:'x'.repeat(141)},{en:'<script>'},{dal:'2026-02-30'},{al:'2026-12-04'}])
    assert.equal((await invia({...dati,...diff})).status,400);
  assert.equal((await invia({...dati,attivo:'1'})).status,303);
  assert.deepEqual(await leggi(),{annuncio:null});
  const st = a.U.ctx.storage;
  await st.put(voce.chiave,{...await st.get(voce.chiave),[voce.campo]:true});
  assert.equal((await invia({...dati,it:'Oggi "A" & B'})).status,303);
  assert.match(await (await worker.fetch(new Request(url),a.env,{})).text(),/Oggi &quot;A&quot; &amp; B/);
  for (const [ora,visibile] of [['04T22:59',false],['04T23:00',true],['06T22:59',true],['06T23:00',false]]) {
    a.orologio.ora = Date.parse('2026-12-'+ora+'Z');
    assert.deepEqual(await leggi(),{annuncio:visibile ? {dal:dati.dal,al:dati.al,testi:{...base.testi,it:'Oggi "A" & B'}} : null});
  }
});
