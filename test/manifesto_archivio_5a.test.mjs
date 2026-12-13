import test from 'node:test';
import assert from 'node:assert/strict';
import {manifesto} from '../strumenti/archivio_affinita.mjs';
import {controllaManifesto} from '../eco/manifesto_archivio_5a.js';
import {archivioHttp} from '../eco/archivio_affinita.js';

const h = Buffer.from(JSON.stringify({contenuto:'01234567-12',vocabolario:'abc',righe:{a:1}}));
const lunghezza = Buffer.alloc(4);
lunghezza.writeUInt32LE(h.length);
const valido = manifesto(Buffer.concat([lunghezza,h]),Buffer.from('esempio'));

test('Formato storico e attuale, versione del contenuto invariata',()=>{
  assert.equal(valido.version,1);
  assert.equal(controllaManifesto(valido),valido);
  const {version,...storico}=valido;
  const avvisi=[];
  assert.deepEqual(controllaManifesto(storico,x=>avvisi.push(x)),valido);
  assert.equal(avvisi.length,1);
  assert.equal(Object.hasOwn(storico,'version'),false);
  const alternativo={...valido,pesi:[54.2,38.5,1,6.3]};
  assert.equal(controllaManifesto(alternativo),alternativo);
});

test('Schema incompatibile o descrittori incompleti non espongono il contenuto nel log',()=>{
  for (const modifica of [{version:2},{version:null},{version:'1'},{formato:2},{formato:null},
    {versione:'segreto'},{parti:[]},{parti:[valido.parti[0],null]},{motivi:null},
    {crc:'segreto'},{byte:valido.byte+1},{soluzioni:0},{firma:''},{pesi:[1,2,3,'4']}]) {
    const avvisi=[];
    assert.throws(()=>controllaManifesto({...valido,...modifica},x=>avvisi.push(x)),/non valido/);
    assert.deepEqual(avvisi,['affinita-archivio.json incompatibile']);
  }
});

test('Nessuna parte scaricata su manifesto errato, nuovo tentativo dopo il ripristino',async()=>{
  const base='/api/affinita/archivio';
  const richieste=[];
  let dati={...valido,motivi:null};
  const env={ASSETS:{fetch:async req=>{
    richieste.push(new URL(req.url).pathname);
    return Response.json(dati);
  }}};
  const leggi=p=>archivioHttp(new Request('https://example.test'+p),env,p);
  const errore=await leggi(base+'/'+valido.versione+'/motivi');
  assert.equal(errore.status,503);
  assert.equal(errore.headers.get('retry-after'),'300');
  dati=valido;
  const r=await leggi(base);
  assert.equal(r.status,200);
  assert.equal((await r.json()).version,1);
  assert.equal(richieste.length,2);
  assert.ok(richieste.every(x=>x.endsWith('/affinita-archivio.json')));
});
