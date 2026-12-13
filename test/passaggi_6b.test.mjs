import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {contaEventi,riepilogo} from '../eco/imbuto.js';
import worker from '../eco/worker_avventure.js';

const giorno = 86400000;
const inizio = Date.parse('2026-10-24T12:00Z');
const evento = (d,tipo='avvio',risolta=false) => ({
  dispositivo:'tel-ottobre',tipo,risolta,primo:d===0,quando:new Date(inizio+d*giorno).toISOString()
});

test('Imbuto · passi distinti e denominatori solo dopo la chiusura del giorno',async()=>{
  const st=crea().R.ctx.storage;
  const leggi=d=>riepilogo(st,30,inizio+d*giorno);
  assert.deepEqual((await leggi(0)).percentuali,{gioc:null,trov:null,g2:null,g7:null});
  for(const [e,valori] of [
    [evento(0),[1,0,0,0,0]], [evento(0,'partita'),[1,1,0,0,0]],
    [evento(1,'partita',true),[1,1,1,1,0]], [evento(7),[1,1,1,1,1]]
  ]){
    const ora=Date.parse(e.quando);
    await contaEventi(st,[e,e],ora);
    await contaEventi(st,[e],ora);
    const {inst,gioc,trov,g2,g7}=(await riepilogo(st,30,ora)).totale;
    assert.deepEqual([inst,gioc,trov,g2,g7],valori);
    if(ora===inizio+giorno) assert.equal((await leggi(1)).percentuali.g2,null);
  }
  assert.equal((await leggi(7)).percentuali.g7,null);
  assert.deepEqual((await leggi(8)).percentuali,{gioc:100,trov:100,g2:100,g7:100});
  assert.equal((await leggi(30)).righe.length,0);
});

test('Imbuto · salta avvio e giorno successivo, cambio ora e mezzanotte a Roma',async()=>{
  const st=crea().R.ctx.storage;
  const ora=inizio+10*giorno;
  await contaEventi(st,[evento(0,'partita',true),evento(8),
    {...evento(0),dispositivo:'web-123',quando:'2026-10-25T22:59:59Z'},
    {...evento(1),dispositivo:'web-123',quando:'2026-10-25T23:00:00Z'}],ora);
  const r=await riepilogo(st,30,ora);
  assert.deepEqual(r.totale,{inst:2,gioc:1,trov:1,g2:1,g7:1,web:1});
  assert.deepEqual(r.righe.map(x=>[x.giorno,x.g2,x.g7]),[['2026-10-25',1,0],['2026-10-24',0,1]]);
});

test('Sfida · ospite dopo una vittoria, data passata e lingua esplicita',async()=>{
  const a=crea();
  const e={...evento(0,'partita',true),enigma:'aehtra-42',quando:new Date().toISOString()};
  assert.equal((await a.chiama('/api/fb/eventi',{corpo:[e]})).j.salvati,1);
  for(const query of ['?l=fr','?expires=1&l=fr']){
    const r=await worker.fetch(new Request('https://cindrime.eu/e/aehtra-42'+query,
      {headers:{'accept-language':'de'}}),a.env,{waitUntil(){}});
    assert.equal(r.status,200);
    const html=await r.text();
    assert.match(html,/<html lang="fr">/);
    assert.ok(html.includes('href="/gioco/?e=aehtra-42"'));
    assert.ok(!html.includes(e.dispositivo));
  }
  const {gioc,trov}=(await riepilogo(a.R.ctx.storage)).totale;
  assert.deepEqual([gioc,trov],[1,1]);
});

test('Sfida · separatori estranei e codice troppo lungo',async()=>{
  const id='a'.repeat(90);
  const r=await worker.fetch(new Request('https://cindrime.eu/e/abc%20%2F'+id+'?l=xx',
    {headers:{'accept-language':'es-MX'}}),crea().env,{waitUntil(){}});
  const html=await r.text();
  assert.equal(r.status,200);
  assert.match(html,/<html lang="es">/);
  assert.ok(html.includes('href="affinity://enigma/abc'+'a'.repeat(77)+'"'));
});
