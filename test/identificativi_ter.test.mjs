import test from 'node:test';
import assert from 'node:assert/strict';
import {duplicati,gruppi} from '../tool/identificativi_ter.mjs';
test('ID distinti fra tipi di premio e attività',()=>{
  const g=gruppi();
  for(const l of Object.values(g))assert.ok(l.length>0);
  assert.ok(g.badge.includes('badge_100'));
  assert.ok(g.titoli.includes('t30'));
  assert.deepEqual(duplicati(g),[]);
  assert.deepEqual(duplicati({evento:['x'],titolo:['x']}),[['x','evento','titolo']]);
});
