import test from 'node:test';
import assert from 'node:assert/strict';
import {crc32,manifesto} from '../strumenti/archivio_affinita.mjs';
import {pesi4,centesimi4} from '../eco/affinita.js';

const base='/api/affinita/archivio';
async function prova(nome,parti,bytes){
  // Ogni ambiente simula una nuova istanza con cache propria.
  const {archivioHttp}=await import('../eco/archivio_affinita.js?caso='+nome);
  const m={formato:1,versione:'abcdef12-2',firma:'demo',parti};
  const env={ASSETS:{fetch:async r=>r.url.endsWith('.json')?Response.json(m):new Response(bytes)}};
  return p=>archivioHttp(new Request('https://example.org'+base+p),env,base+p);
}

test('Archivio · intestazione vuota e manifesto senza parti',async()=>{
  assert.throws(()=>manifesto(new Uint8Array(),new Uint8Array()),SyntaxError);
  const get=await prova('vuoto',[],null);
  assert.equal((await get('/abcdef12-2/0')).status,404);
});

test('Archivio · versione vecchia e differenza tra CRC atteso e dati alterati',async()=>{
  const atteso=crc32(Uint8Array.of(12,13));
  const get=await prova('alterato',[{crc:atteso}],Uint8Array.of(12,14));
  assert.equal((await get('/abcdef12-1/0')).status,404);
  const r=await get('/abcdef12-2/0');
  assert.equal(r.headers.get('x-affinity-crc'),atteso);
  assert.notEqual(crc32(new Uint8Array(await r.arrayBuffer())),atteso);
});

test('Pesi · somma nulla rifiutata, tre zeri ammessi e risultato deterministico',()=>{
  assert.equal(pesi4({AFFINITY_PESI_4:'0,0,0,0'}),null);
  const p=pesi4({AFFINITY_PESI_4:'0,100,0,0'});
  for(let i=0;i<100;i++) assert.equal(centesimi4([i,32.51,100-i,i],p),3251);
});
