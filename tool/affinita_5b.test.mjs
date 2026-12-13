// Eseguire sulla #197 o #200 con node --test tool/affinita_5b.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import * as modello from '../eco/affinita.js';
import { existsSync } from 'node:fs';

test('Quattro pesi · estremi, valori esclusi e ripetibilità', {skip: !modello.pesi4}, () => {
  const leggi = s => modello.pesi4({AFFINITY_PESI_4:s});
  for (const s of ['0,0,0,0','101,-1,0,0','NaN,0,0,100','99,0,0,0','100,0,0']) assert.equal(leggi(s),null);
  for (let i=0;i<4;i++) {
    const pesi = [0,0,0,0];
    pesi[i]=100;
    assert.deepEqual(leggi(pesi.join(',')),pesi);
    for (const [valore,atteso] of [[-1,0],[0,0],[54.25,5425],[100,9999]]) {
      const dati = [33,44,55,66];
      dati[i]=valore;
      for(let j=0;j<3;j++) assert.equal(modello.centesimi4(dati,pesi),atteso);
    }
  }
});

const archivio = new URL('../eco/archivio_affinita.js',import.meta.url);
test('Archivio · ripresa dopo errore, versione, integrità e parti mancanti', {skip: !existsSync(archivio)}, async () => {
  const {archivioHttp,versioneRighe} = await import(archivio);
  const base='/api/affinita/archivio';
  const m={formato:1,versione:'abcdef12-1',parti:[{crc:'123'}],firma:'f'};
  let pronto=false;
  const env={ASSETS:{fetch:async r=> !pronto ? new Response(null,{status:503}) :
    r.url.endsWith('.json') ? Response.json(m) : new Response('abc')}};
  const get=(p='',method='GET')=>archivioHttp(new Request('https://example.org'+base+p,{method}),env,base+p);
  assert.equal((await get('','POST')).status,405);
  assert.equal((await get()).status,503);
  pronto=true;
  assert.equal((await (await get()).json()).allineato,true);
  env.AFFINITY_PESI_4='0,0,0,100';
  assert.equal((await (await get()).json()).allineato,false);
  assert.equal(versioneRighe('f',env),'f-4p0_0_0_100');
  for(const p of ['/abcdef12-0/0','/abcdef12-1/1','/abcdef12-1/2']) assert.equal((await get(p)).status,404);
  const p='/abcdef12-1/0';
  assert.equal(await (await get(p)).text(),'abc');
  const head=await get(p,'HEAD');
  assert.equal(head.headers.get('x-affinity-crc'),'123');
  assert.equal(await head.text(),'');
});
