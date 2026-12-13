import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {consegna} from '../eco/posta_programmata_5a.js';

test('Posta amministrativa senza premi, consegna unica anche dopo lettura e cancellazione',async()=>{
  const a=crea(), st=a.U.ctx.storage, origin='https://affinity.test';
  const url=origin+'/api/admin/posta-programmata?k='+a.env.AFFINITY_TOKEN;
  const modulo=await (await a.U.fetch(new Request(url))).text();
  const id=modulo.match(/name="id" value="([^"]+)"/)[1];
  const invia=()=>a.U.fetch(new Request(url,{method:'POST',headers:{origin},
    body:new URLSearchParams({id,data:'2026-12-05T11:00',it:'Ciao',en:'Hello',monete:'500'})}));
  assert.equal((await invia()).status,200);
  assert.equal((await invia()).status,200);
  for(const lingua of ['fr','en','de']) await st.put('u:'+lingua,{creato:'2026-12-01',lingua});
  await consegna(st,'fr',a.orologio.ora);
  assert.equal(await st.get('r:fr'),undefined);
  await st.delete('u:de');
  const leggi=l=>consegna(st,l,a.orologio.ora+3600000);
  await Promise.all(['fr','fr','en','de'].map(leggi));
  const posta=await st.get('r:fr');
  assert.equal(posta.length,1);
  assert.equal(posta[0].messaggio,'Ciao');
  assert.equal(posta[0].monete,0);
  assert.equal((await st.get('r:en'))[0].messaggio,'Hello');
  assert.equal(await st.get('r:de'),undefined);
  await st.delete('r:fr');
  await leggi('fr');
  assert.deepEqual(await st.get('r:fr')??[],[]);
});
