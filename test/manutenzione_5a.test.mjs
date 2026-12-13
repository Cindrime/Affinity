import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Avviso pubblico solo durante la manutenzione, estremi inclusivo ed esclusivo',async()=>{
  const a=crea({ASPETTO:{idFromName:()=>1,get:()=>({fetch:async()=>Response.json({regole:{}})})}});
  let ora=Date.parse('2026-12-15T10:00Z');
  a.U.adesso=()=>ora;
  const leggi=async()=>{
    const r=await a.chiama('/api/interruttori');
    assert.equal(r.status,200);
    return r.j.manutenzione;
  };
  assert.equal(await leggi(),undefined);
  const salva=fine=>a.U.fetch(new Request('https://affinity.test/api/admin/manutenzione?k='+a.env.AFFINITY_TOKEN,{
    method:'POST',headers:{origin:'https://affinity.test'},body:new URLSearchParams({inizio:'2026-12-15T10:00',fine,attivo:'on'})
  }));
  assert.equal((await salva('2026-12-15T09:00')).status,400);
  assert.equal((await salva('2026-12-15T11:00')).status,303);
  ora--;
  assert.equal(await leggi(),undefined);
  ora++;
  assert.deepEqual(Object.keys((await leggi()).testi).sort(),['de','en','es','fr','it','pt-BR']);
  ora+=3599999;
  assert.equal((await leggi()).fine,'2026-12-15T11:00Z');
  ora++;
  assert.equal(await leggi(),undefined);
});
