import test from 'node:test';
import assert from 'node:assert/strict';
import {verifica,intervallo,data} from '../tool/calendari_ter.mjs';
test('Eventi inclusivi, calendario e fasce 2026–2027',()=>{
  assert.ok(verifica().fasce>=400);
  assert.throws(()=>data('2026-02-29'));
  assert.throws(()=>intervallo('2026-12-11','2026-12-10',2026));
  assert.throws(()=>intervallo('2027-01-01','2027-01-02',2026));
  intervallo('2026-12-31','2027-01-01',2026);
});
