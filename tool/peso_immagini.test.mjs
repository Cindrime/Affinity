import { test } from 'node:test';
import assert from 'node:assert/strict';
import { inventario } from './peso_immagini.mjs';
import { mkdtempSync, mkdirSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

test('Soglia stretta, ordine e risorse protette', t => {
  const dir = mkdtempSync(join(tmpdir(), 'peso-'));
  t.after(() => rmSync(dir, {recursive:true, force:true}));
  mkdirSync(join(dir,'grafica/marchio'),{recursive:true});
  for (const [nome, n] of [['a.jpg',300000],['b.WEBP',300001],['grafica/c.png',12],
      ['grafica/marchio/logo.png',350000],['grafica/icona.png',10],['x.bin',400000]])
    writeFileSync(join(dir,nome),Buffer.alloc(n));
  const { grandi, daValutare } = inventario(dir);
  assert.deepEqual(grandi.map(x=>x.nome), ['grafica/marchio/logo.png','b.WEBP']);
  assert.deepEqual(daValutare.map(x=>x.nome), ['grafica/c.png']);
});
