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

// Gli errori applicativi già in formato {errore: stringa} conservano i testi letti dall'app.
for (const [path,status] of [
  ['/api/acc/apple',401],['/api/acc/parere',400],['/api/acc/push-token',400],
  ['/api/acc/giocatore-segnala',404],['/api/acc/giocatore-blocca',404]
]) test(path+' errori applicativi',async()=>{
  const a=crea({APPLE_CHIAVI_FETCH:async()=>{throw Error('rete disattivata')}});
  const token=(path.includes('giocatore-')||path.endsWith('push-token'))?(await a.giocatore('Giada')).token:undefined;
  const r=await a.chiama(path,{token,corpo:{}});
  assert.equal(r.status,status);
  assert.deepEqual(Object.keys(r.j),['errore']);
  assert.equal(typeof r.j.errore,'string');
  assert.ok(r.j.errore.trim());
});
for(const nome of ['numerini','registro','pubblicita','elimina-account','codice-password',
  'pareri','push','push-traduci','errori','imbuto']){
  test('/api/gestione/'+nome+' richiede ruolo admin',async()=>{
    const r=await crea().chiama('/api/gestione/'+nome);
    assert.equal(r.status,403);
    assert.deepEqual(Object.keys(r.j),['errore']);
    assert.equal(typeof r.j.errore,'string');
  });
}
