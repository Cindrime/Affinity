import test from 'node:test';
import assert from 'node:assert/strict';
import base from '../eco/eventi_5a.json' with {type:'json'};
import {aggiorna,eventi} from '../eco/eventi_5a.js';
import {storage} from './ambiente.mjs';

test('sei bozze valide per il pannello, calendario e singoli eventi spenti',async()=>{
  assert.equal(base.attivo,false);
  const prove=base.eventi.filter(e=>e.id!=='notte-stelle');
  assert.deepEqual(prove.map(e=>e.id),['natale','capodanno','pasqua','estate','halloween','compleanno-prova']);
  const compleanno=prove.find(e=>e.id==="compleanno-prova");
  assert.equal(compleanno.dal,"2027-11-25");
  assert.equal(compleanno.al,compleanno.dal);
  let cfg={eventi:[],attivo:true};
  const st=storage();
  for(const e of prove){
    assert.equal(e.attivo,false);
    assert.deepEqual(Object.keys(e.nome).sort(),['de','en','es','fr','it','pt-BR']);
    for(const n of Object.values(e.nome)) assert.ok(n.trim() && n.length<=60);
    cfg=aggiorna(cfg,new URLSearchParams({...e,...e.nome,azione:'crea'}));
    assert.deepEqual(cfg.eventi.at(-1),e);
    await st.put('eventi:v1',cfg);
    const r=await eventi(new Request('https://x/api/eventi'),st,'',Date.parse(e.dal+'T12:00Z'));
    assert.deepEqual((await r.json()).eventi,[]);
  }
});
