import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import worker from '../eco/worker_avventure.js';
import {INTERRUTTORI} from '../eco/interruttori.js';
import base from '../eco/limite_club_5a.json' with {type:'json'};

test('Club al limite e già oltre soglia, configurazione e lingue',async()=>{
  const a=crea(), st=a.U.ctx.storage, v=INTERRUTTORI.find(x=>x.id==='limite-club');
  const capo=await a.giocatore('capo'), socio=await a.giocatore('socio'), terzo=await a.giocatore('terzo');
  const nome='Lune';
  const api=(g,via,lingua='it')=>a.chiama('/api/acc/club-'+via,{token:g.token,corpo:{nome,lingua}});
  const origin='https://affinity.test', url=origin+'/api/admin/limite-club?k='+a.env.AFFINITY_TOKEN;
  const imposta=massimo=>worker.fetch(new Request(url,{method:'POST',headers:{origin},body:new URLSearchParams({massimo})}),a.env,{});
  assert.equal((await a.chiama('/api/admin/limite-club')).status,403);
  assert.equal((await imposta(31)).status,400);
  assert.equal((await api(capo,'crea')).status,200);
  await st.put(v.chiave,{massimo:2,[v.campo]:true});
  assert.equal((await api(socio,'entra')).status,200);
  for (const [l,t] of Object.entries(base.testi)){
    const r=await api(terzo,'entra',l);
    assert.equal(r.status,409);
    assert.equal(r.j.errore,t.replace('{n}','2'));
  }
  assert.equal((await imposta(1)).status,303);
  assert.equal((await api(terzo,'entra')).status,409);
  assert.deepEqual((await st.get('cl:lune')).membri,[capo.id,socio.id]);
  assert.equal(await st.get('ucl:'+terzo.id),undefined);
  await st.put(v.chiave,{attivo:false,massimo:1});
  assert.equal((await api(terzo,'entra')).status,200);
});
