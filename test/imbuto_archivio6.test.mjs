import test from 'node:test';
import assert from 'node:assert/strict';
import {storage,crea} from './ambiente.mjs';
import {contaEventi,riepilogo} from '../eco/imbuto.js';
import worker from '../eco/worker_avventure.js';

test('mezzanotte di Roma, passi saltati e doppi, ritorni D1 e D7',async()=>{
  const st=storage(), ora=Date.parse('2026-03-07T12:00Z');
  const evento=(quando,tipo='avvio',risolta=false,dispositivo='telefono')=>({tipo,quando,risolta,dispositivo});
  const eventi=[evento('2026-02-28T22:59:59Z'),evento('2026-02-28T23:00:00Z','partita'),
    evento('2026-03-01T10:00Z','partita',true),evento('2026-03-07T10:00Z'),
    evento('2026-03-01T09:00Z','partita',true,'web-senza-avvio')];
  for(let i=0;i<2;i++) await contaEventi(st,eventi,ora);
  const d=await riepilogo(st,10,ora);
  assert.deepEqual(d.totale,{inst:2,gioc:2,trov:2,g2:1,g7:1,web:1});
  assert.equal(d.righe.find(r=>r.giorno==='2026-02-28').g2,1);
});
test('link pubblici storici, ospite, lingua e parametri ignorati',async()=>{
  const a=crea();
  for(const fine of ['','?scade=1','?giocato=1']){
    const r=await worker.fetch(new Request('https://cindrime.eu/e/prova'+fine,{headers:{'accept-language':'fr-FR'}}),a.env,{waitUntil(){}});
    assert.equal(r.status,200);
    const html=await r.text();
    assert.match(html,/lang="fr"/);
    assert.match(html,/affinity:\/\/enigma\/prova"/);
  }
  const r=await worker.fetch(new Request('https://cindrime.eu/e/a%3C%22b'),a.env,{waitUntil(){}});
  assert.match(await r.text(),/affinity:\/\/enigma\/ab"/);
});
test('manifesto assente, vuoto, corrotto, vecchio e pesi nulli',async()=>{
  const {archivioHttp,versioneRighe}=await import('../eco/archivio_affinita.js?prova6');
  let file='';
  const env={ASSETS:{fetch:async()=>new Response(file)},AFFINITY_PESI_4:'0,0,0,0'};
  const leggi=(suffix='')=>archivioHttp(new Request('https://affinity.test/'),env,'/api/affinita/archivio'+suffix);
  for(file of ['', '{', '{}','{"formato":0,"parti":[],"versione":"12345678-1"}']) assert.equal((await leggi()).status,503);
  file=JSON.stringify({formato:1,versione:'12345678-2',firma:'abc',parti:[]});
  const m=await (await leggi()).json();
  assert.equal(m.pesiServer,null);
  assert.equal(versioneRighe('abc',env),'abc');
  assert.deepEqual(await (await leggi()).json(),m);
  for(const x of ['/12345678-1/0','/12345678-2/0']) assert.equal((await leggi(x)).status,404);
});
