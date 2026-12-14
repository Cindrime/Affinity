import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import worker from '../eco/worker_avventure.js';
import {crea} from './ambiente.mjs';

// Contratto del router locale. Nessuna connessione o credenziale reale.
const sorgente = file => readFileSync(new URL('../'+file,import.meta.url),'utf8');
const principale = sorgente('worker.js');
const aggiunte = sorgente('eco/worker_avventure.js');
const pannello = principale.split('if (u.pathname.startsWith("/api/gestione/")) {')[1].split('if (u.pathname === "/api/admin/')[0];
const rotte = new Set();
for (const [,via] of (principale+'\n'+aggiunte).matchAll(/['"](\/api\/(?:admin|gestione)\/[\w./-]+)['"]/g)) if (!via.endsWith('/')) rotte.add(via);
for (const [,azione] of (pannello+'\n'+sorgente('eco/aspetto.js')).matchAll(/\bcosa\s*===?\s*['"]([\w.-]+)['"]/g)) {
  rotte.add('/api/gestione/'+azione);
}

for (const errata of [false,true]) {
  test('Accesso locale al pannello con autorizzazione '+(errata?'non valida':'assente'),async t=>{
    t.mock.method(globalThis,'fetch',async()=>{throw Error('Rete disattivata')});
    assert.ok(rotte.size>=130);
    assert.ok(rotte.has('/api/admin/cache/daily'));
    assert.ok(rotte.has('/api/gestione/registro'));
    const scritture = new Set(['/api/gestione/avventura-importa','/api/gestione/avventura-enigma-modifica']);
    for (const via of rotte) {
      const {env}=crea({ASPETTO:{idFromName:()=>1,get:()=>{throw Error('Accesso inatteso')}}});
      const url=new URL(via,'https://affinity.test');
      const headers={};
      if(errata) {
        url.searchParams.set('k','non-valida');
        headers.authorization='Bearer non-valida';
      }
      const method=scritture.has(via)?'POST':'GET';
      const r=await worker.fetch(new Request(url,{headers,method}),env,{waitUntil(){}});
      assert.ok([401,403].includes(r.status),via+' '+r.status);
      const testo=await r.text();
      if (testo) {
        const risposta=JSON.parse(testo);
        assert.deepEqual(Object.keys(risposta),['errore'],via);
        assert.ok(['accesso_negato','Solo per gli admin.'].includes(risposta.errore),via);
      }
    }
    t.diagnostic(rotte.size+' percorsi');
  });
}
