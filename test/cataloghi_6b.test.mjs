import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {verifica} from '../tool/cataloghi_6b.mjs';

test('Cataloghi locali · ID, prezzi e nomi in sei lingue', () => {
  const r = verifica();
  assert.ok(r.totale >= 300);
  assert.deepEqual(r.errori, []);
});
test('Cataloghi locali · intercetta duplicati, prezzo negativo e nomi senza traduzione', () => {
  const src = readFileSync(new URL('../apps/gioco/lib/servizi/premi.dart', import.meta.url),'utf8');
  const {errori} = verifica(src.replace("'t2'", "'t1'").replace('=> 300,', '=> -1,').replace('Cartografo astrale','Nome fittizio'));
  assert.ok(errori.includes('ID t1'));
  assert.ok(errori.includes('Prezzi'));
  assert.equal(errori.filter(x => x.endsWith('Nome fittizio')).length, 5);
});
