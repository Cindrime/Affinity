import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {INTERRUTTORI} from '../eco/interruttori.js';

test('La tabella corrente documenta ogni ID e il suo predefinito',()=>{
  const testo=readFileSync(new URL('../docs/INTERRUTTORI.md',import.meta.url),'utf8');
  const tabella=testo.split('<!-- elenco-inizio -->')[1]?.split('<!-- elenco-fine -->')[0];
  assert.ok(tabella);
  const righe=tabella.trim().split('\n').slice(2);
  const attese=new Map();
  for (const v of INTERRUTTORI) {
    const dati=[v.sezione,v.predefinito?'acceso':'spento',v.cosa];
    if(attese.has(v.id)) assert.deepEqual(dati,attese.get(v.id),'Definizioni discordanti per '+v.id);
    attese.set(v.id,dati);
  }
  for (const riga of righe) {
    const [id,...dati]=riga.split('|').slice(1,-1).map(x=>x.trim());
    assert.ok(attese.has(id),'ID sconosciuto o duplicato '+id);
    assert.deepEqual(dati,attese.get(id),id);
    attese.delete(id);
  }
  assert.deepEqual([...attese.keys()],[],'Interruttori mancanti');
});
