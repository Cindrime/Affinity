import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {ACCESE_13_12,ACCESE_13_12_B,ACCESE_13_12_C,perId} from '../eco/interruttori.js';

test('Ogni interruttore dei tre gruppi compare una volta col nome del pannello',()=>{
  const testo=readFileSync(new URL('../docs/ACCESE_13_DICEMBRE_5A.md',import.meta.url),'utf8');
  const righe=[...testo.matchAll(/^\| ([^|]+) \| [^|]+ \| `([^`]+)` \|$/gm)];
  const attesi=[...ACCESE_13_12,...ACCESE_13_12_B,...ACCESE_13_12_C];
  assert.equal(new Set(attesi).size,22);
  assert.deepEqual(righe.map(m=>m[2]).sort(),attesi.sort());
  for(const [,nome,id] of righe) {
    const v=perId.get(id);
    assert.equal(nome,v.nome);
    // Stessi campi di AdminInterruttori._passa, filtro Tutti.
    const indice=[v.nome,v.cosa,v.id].join(' ').toLowerCase();
    for(const q of [nome,id.toUpperCase()]) assert.ok(indice.includes(q.trim().toLowerCase()));
  }
});
