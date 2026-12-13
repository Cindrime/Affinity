import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import worker from '../eco/worker_avventure.js';
import {INTERRUTTORI} from '../eco/interruttori.js';
import base from '../eco/limite_amici_5a.json' with {type:'json'};

test('limite bilaterale, nessuna modifica parziale o rimozione, pannello protetto',async()=>{
  const a=crea(), st=a.U.ctx.storage, v=INTERRUTTORI.find(x=>x.id==='limite-amici');
  const x=await a.giocatore('luna'), y=await a.giocatore('sole'), z=await a.giocatore('mare');
  const aggiungi=(io,altro,lingua='it')=>a.chiama('/api/acc/amico-aggiungi',{token:io.token,corpo:{codice:altro.nick,lingua}});
  const origin='https://affinity.test', url=origin+'/api/admin/limite-amici?k='+a.env.AFFINITY_TOKEN;
  const imposta=massimo=>worker.fetch(new Request(url,{method:'POST',headers:{origin},body:new URLSearchParams({massimo})}),a.env,{});
  assert.equal((await a.chiama('/api/admin/limite-amici')).status,403);
  assert.equal((await imposta(101)).status,400);
  assert.equal((await imposta(2)).status,303);
  assert.equal((await st.get(v.chiave)).attivo,false);
  assert.equal((await aggiungi(x,y)).status,200);
  await st.put(v.chiave,{massimo:2,[v.campo]:true});
  assert.equal((await aggiungi(x,z)).status,200);
  assert.equal((await aggiungi(x,z)).status,200);
  const altro=await a.giocatore('notte');
  for(const [l,testo] of Object.entries(base.testi)){
    const r=await aggiungi(altro,x,l);
    assert.equal(r.status,409);
    assert.equal(r.j.errore,testo.replace('{n}','2'));
  }
  assert.deepEqual(await st.get('am:'+altro.id) || [],[]);
  assert.equal((await imposta(1)).status,303);
  assert.equal((await aggiungi(x,altro)).status,409);
  assert.deepEqual(await st.get('am:'+x.id),[y.id,z.id]);
  await st.put(v.chiave,{attivo:false,massimo:1});
  assert.equal((await aggiungi(x,altro)).status,200);
});
