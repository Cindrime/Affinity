import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {INTERRUTTORI} from '../eco/interruttori.js';
import base from '../eco/sola_lettura_5a.json' with {type:'json'};

test('profilo e classifica consultabili, salvataggi sospesi e ripristino',async()=>{
  const a=crea(), g=await a.giocatore('luna'), st=a.U.ctx.storage;
  const v=INTERRUTTORI.find(x=>x.id==='sola-lettura');
  assert.equal(v.predefinito,false);
  const salva=(n,lingua)=>a.chiama('/api/acc/salva',{token:g.token,corpo:{dati:{n},lingua}});
  assert.equal((await salva(1,'it')).status,200);
  await st.put(v.chiave,{[v.campo]:true});
  const prima=structuredClone(st.mem);
  for(const [l,errore] of Object.entries(base.testi)){
    const r=await salva(2,l);
    assert.equal(r.status,503);
    assert.equal(r.j.errore,errore);
  }
  assert.equal((await a.chiama('/api/acc/esci',{token:g.token})).status,503);
  assert.equal((await a.chiama('/api/acc/io',{token:g.token})).status,200);
  assert.equal((await a.chiama('/api/acc/classifica',{token:g.token,corpo:{lingua:'en'}})).status,200);
  assert.deepEqual(st.mem,prima);
  assert.equal((await a.chiama('/api/gestione/interruttori',{token:g.token,corpo:{id:v.id,acceso:false}})).status,403);
  await st.put(v.chiave,{[v.campo]:false});
  assert.equal((await salva(3,'it')).status,200);
});
