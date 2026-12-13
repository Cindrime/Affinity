import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {corrente} from '../eco/modalita_settimana.js';
import base from '../eco/modalita_settimana.json' with {type:'json'};

test('cambio a mezzanotte di Roma, anche dopo i cambi di ora',()=>{
  for(const fine of ['2026-12-13T23:00Z','2027-03-28T22:00Z','2027-10-31T23:00Z']){
    const t=Date.parse(fine);
    assert.notEqual(corrente(t-1,'it').modalita,corrente(t,'it').modalita);
    assert.equal(new Date(corrente(t,'it').dal).getUTCDay(),1);
  }
  for(const settimana of base.settimane) for(const l of ['it','en','es','de','fr','pt-BR']) assert.ok(settimana[l]?.trim());
});
test('pubblico senza modalità finché il pannello non attiva la regola',async()=>{
  const a=crea(), path='/api/modalita-settimana', admin='/api/admin/modalita-settimana';
  a.orologio.ora=Date.parse('2026-12-13T23:00Z');
  assert.deepEqual((await a.chiama(path)).j,{version:1,attivo:false});
  assert.equal((await a.chiama(admin)).status,403);
  const r=await a.U.fetch(new Request('https://x'+admin+'?k='+a.env.AFFINITY_TOKEN,{
    method:'POST',headers:{origin:'https://x'},body:new URLSearchParams({attivo:1})}));
  assert.equal(r.status,303);
  for(const [lingua,testo] of Object.entries(base.settimane[1])) {
    if(lingua==='id') continue;
    const {j}=await a.chiama(path+'?lingua='+lingua);
    assert.deepEqual(j,{version:1,attivo:true,dal:'2026-12-14',modalita:'detective',testo,lingua});
  }
});
