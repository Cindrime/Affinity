import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {ACCESE_13_12,ACCESE_13_12_B,ACCESE_13_12_C,perId} from '../eco/interruttori.js';

test('Ogni interruttore dei tre gruppi compare una volta col nome del pannello',()=>{
  const testo=readFileSync(new URL('../docs/ACCESE_13_DICEMBRE_5A.md',import.meta.url),'utf8');
  const nomi=[...testo.matchAll(/^\| (?!Cerca questo nome)([^|]+) \| (.+) \|$/gm)].map(m=>m[1]);
  const attesi=[...ACCESE_13_12,...ACCESE_13_12_B,...ACCESE_13_12_C].map(id=>perId.get(id).nome);
  assert.equal(new Set(nomi).size,22);
  assert.deepEqual(nomi.sort(),attesi.sort());
});
