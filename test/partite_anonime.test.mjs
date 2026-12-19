import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import * as P from '../eco/partite_anonime.js';

const partita=(extra={})=>({tipo:'partita',giocatore:'mario_rossi',autore:'luisa',modo:'daily',enigma:'enc-G001',parola:'Mare',lingua:'it',risolta:true,indizi:2,secondi:41,
  tentativi:[['onda',71.5],['sale',64]],elo:1234,ricevuto:new Date().toISOString(),...extra});

test('copia anonima: niente nick, né autore, livello a fasce; cursore senza doppioni',async()=>{
  const a=crea(), st=a.R.ctx.storage;
  await st.put({'e:000000001':partita(),'e:000000002':{tipo:'chat',testo:'ciao'},'e:000000003':partita({giocatore:undefined})});
  assert.equal(await P.copiaNuove(st),2);
  assert.equal(await P.copiaNuove(st),0);
  const x=await st.get('partite-anon:v1:000000001');
  assert.equal(JSON.stringify(x).includes('mario'),false);
  assert.equal(JSON.stringify(x).includes('luisa'),false);
  assert.equal(x.livello,1200); assert.equal(x.parola,'mare'); assert.deepEqual(x.tentativi[0],['onda',71.5]);
  await st.put('e:000000004',partita());
  assert.equal(await P.copiaNuove(st),1);
});
test('interruttore spento: non copia, non scarica',async()=>{
  const a=crea(), st=a.R.ctx.storage;
  await st.put('e:000000001',partita()); await st.put(P.chiaveCfg,{attivo:false});
  assert.equal(await P.copiaNuove(st),0);
  assert.equal((await a.chiama('/api/admin/partite-anonime?k='+a.env.AFFINITY_TOKEN)).status,404);
});
test('pannello: serve il token, mostra numeri e scarica JSONL anonimo',async()=>{
  const a=crea(), st=a.R.ctx.storage;
  await st.put({'e:000000001':partita(),'e:000000002':partita()}); await P.copiaNuove(st);
  assert.equal((await a.chiama('/api/admin/partite-anonime')).status,403);
  const k='?k='+a.env.AFFINITY_TOKEN;
  assert.equal((await a.chiama('/api/admin/partite-anonime'+k+'&json')).j.partite,2);
  const r=await P.pannello(new Request('https://x/api/admin/partite-anonime'+k+'&scarica=1'),st,a.env.AFFINITY_TOKEN);
  const righe=(await r.text()).trim().split('\n').map(JSON.parse);
  assert.equal(righe.length,2); assert.equal(righe[0].id,'000000001'); assert.equal('giocatore' in righe[0],false);
});
test('dopo 24 mesi il nick sparisce dall\'originale, la partita recente resta intatta',async()=>{
  const a=crea(), st=a.R.ctx.storage, vecchia=new Date(Date.now()-800*864e5).toISOString();
  await st.put({'e:000000001':partita({ricevuto:vecchia}),'e:000000002':partita(),'archivio-partite:v1:000000009':partita({ricevuto:vecchia})});
  assert.equal(await P.pulisciVecchie(st),2);
  assert.equal('giocatore' in await st.get('e:000000001'),false);
  assert.equal((await st.get('e:000000001')).risolta,true);
  assert.equal((await st.get('e:000000002')).giocatore,'mario_rossi');
  assert.ok(await st.get('partite-anon:v1:000000001'));
  assert.equal('giocatore' in await st.get('archivio-partite:v1:000000009'),false);
  assert.equal(await P.pulisciVecchie(st),0);
});
test('il controllo periodico della Raccolta copia da solo',async()=>{
  const a=crea(), st=a.R.ctx.storage;
  await st.put('e:000000001',partita());
  await a.R.alarm();
  assert.ok(await st.get('partite-anon:v1:000000001'));
});
