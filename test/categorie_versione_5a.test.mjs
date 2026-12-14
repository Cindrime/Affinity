import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {crea} from './ambiente.mjs';

test('Categorie distribuite e risposta leggera mantengono entrambe le versioni',async()=>{
  const leggi = percorso => JSON.parse(readFileSync(new URL('../'+percorso,import.meta.url),'utf8'));
  const dati = leggi('contenuti/categorie.json');
  assert.equal(dati.version,1);
  assert.equal(dati.versione,1);
  assert.deepEqual(dati,leggi('apps/gioco/assets/dati/categorie.json'));
  const a=crea();
  a.env.ASSETS.fetch=async()=>Response.json(dati);
  const r=await a.chiama('/api/categorie?leggero=1');
  assert.equal(r.status,200);
  assert.equal(r.j.version,1);
  assert.equal(r.j.versione,1);
  assert.deepEqual(r.j.tassonomia,dati.tassonomia);
  assert.ok(!Object.hasOwn(r.j,'parole'));
});
