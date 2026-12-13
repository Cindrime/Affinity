import test from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';
import worker from '../eco/worker_avventure.js';
import { contaEventi, riepilogo } from '../eco/imbuto.js';

const ora = Date.parse('2026-03-31T12:00Z');
const avvio = { tipo: 'avvio', primo: true };
const vittoria = { tipo: 'partita', risolta: true };
const casi = [
  ['doppio avvio', [avvio, avvio], [1,0,0,0,0]],
  ['due vittorie', [vittoria, vittoria], [1,1,1,0,0]],
  ['sconfitta', [{tipo:'partita',risolta:false}], [1,1,0,0,0]],
  ['account già attivo', [{...avvio,primo:false}, vittoria], [0,0,0,0,0]],
  ['telefono assente', [{...avvio,dispositivo:''}], [0,0,0,0,0]],
  ['sei giorni', [avvio,{...avvio,d:6}], [1,0,0,0,0]],
  ['settimo giorno ripetuto', [avvio,{...avvio,d:7},{...vittoria,d:7}], [1,1,1,0,1]],
  ['ritorno a due giorni', [avvio,{...avvio,d:2}], [1,0,0,0,0]],
  ['ritorno il giorno dopo', [avvio,{...vittoria,d:1},{...vittoria,d:1}], [1,1,1,1,0]],
  ['mezzanotte di Roma dopo il cambio di ora', [
    {...avvio,quando:'2026-03-29T21:59Z'}, {...vittoria,quando:'2026-03-29T22:00Z'}], [1,1,1,1,0]],
];
for (const [nome,eventi,atteso] of casi) test('Imbuto · '+nome, async () => {
  const st = crea().R.ctx.storage;
  for (const {d=0,...evento} of eventi) {
    await contaEventi(st,[{dispositivo:'tel-1234567890',quando:new Date(ora-(9-d)*86400000).toISOString(),...evento}],ora);
  }
  const {inst,gioc,trov,g2,g7} = (await riepilogo(st,30,ora)).totale;
  assert.deepEqual([inst,gioc,trov,g2,g7],atteso);
});

test('Sfida pubblica · un ospite riapre lo stesso indirizzo in un’altra lingua anche dopo la data indicata', async () => {
  const a = crea();
  const url = 'https://cindrime.eu/e/aehtra-42?expires=1';
  const dispositivo = 'tel-1234567890';
  const esito = await a.chiama('/api/fb/eventi',{corpo:[
    {...avvio,dispositivo},
    {...vittoria,dispositivo,enigma:'aehtra-42',lingua:'it'}
  ]});
  assert.equal(esito.status,200);
  assert.equal(esito.j.salvati,1);
  const st = a.R.ctx.storage;
  assert.equal((await riepilogo(st)).totale.trov,1);
  for (const lingua of ['it','fr','de']) {
    const r = await worker.fetch(new Request(url,{headers:{'accept-language':lingua}}),a.env,{waitUntil(){}});
    assert.equal(r.status,200);
    assert.equal(r.headers.get('cache-control'),'no-store');
    const html = await r.text();
    assert.ok(html.includes('<html lang="'+lingua+'">'));
    assert.ok(html.includes('href="/gioco/?e=aehtra-42"'));
    assert.ok(!html.includes('expires=1'));
    assert.ok(!html.includes(dispositivo));
  }
  const {gioc,trov} = (await riepilogo(st)).totale;
  assert.deepEqual([gioc,trov],[1,1]);
});
