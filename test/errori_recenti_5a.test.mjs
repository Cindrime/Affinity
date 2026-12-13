import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import worker from '../eco/worker_avventure.js';
import {creaLimite} from '../eco/limiti_5a.js';

for (const [path,method,status,errore] of [
  ['/api/motore/it/vettori.bin','GET',404,'non_trovato'],
  ['/api/diario-lingue','GET',403,'accesso_negato'],
  ['/api/imbuto/link','POST',400,'dati_non_validi'],
  ['/daily/scheda/invalida','GET',404,'non_trovato'],
  ['/condividi/it/daily/3','POST',405,'metodo_non_consentito'],
  ['/api/affinita/archivio','POST',405,'metodo_non_consentito'],
  ['/api/affinita/archivio/00000000-1/0','GET',503,'non_disponibile'],
  ['/api/acc/admin-fasce','GET',403,'accesso_negato']
]) test(path, async()=>{
  const a=crea({ALLUSIVE_CONDIVISIONE_ATTIVA:'1',ASSETS:{fetch:async()=>new Response(null,{status:503})}});
  const req=new Request('https://x'+path,{method});
  const r=path.endsWith('admin-fasce')?await a.U.fetch(req):await worker.fetch(req,a.env,{waitUntil(){}});
  assert.equal(r.status,status);
  assert.equal(r.headers.get('cache-control'),'no-store');
  assert.deepEqual(await r.json(),{errore});
  if(status===503) assert.equal(r.headers.get('retry-after'),'300');
  if(path.startsWith('/condividi')) assert.equal(r.headers.get('allow'),'GET, HEAD');
});
for (const path of ['/daily/scheda/it/1/1/1','/api/eventi']) test('limite '+path,async()=>{
  const limite=creaLimite(),req=new Request('https://x'+path);
  for(let i=0;i<60;i++) limite(req,1000);
  const r=limite(req,1000);
  assert.equal(r.status,429);
  assert.equal(r.headers.get('retry-after'),'59');
  assert.deepEqual(await r.json(),{errore:'limite_raggiunto'});
});
test('limite di dimensione del link',async()=>{
  const r=await crea().chiama('/api/imbuto/link',{corpo:{cosa:'x'.repeat(201)},intestazioni:{'content-length':'212'}});
  assert.deepEqual(r,{status:413,j:{errore:'richiesta_grande'}});
});
