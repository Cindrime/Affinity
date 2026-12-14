import test from 'node:test';
import assert from 'node:assert/strict';
import {dominioSecondario} from '../eco/domini_secondari.js';

test('rinvia solo dominio nudo e www dei domini secondari', () => {
  for (const h of ['cindrime.it', 'www.cindrime.it', 'www.cindrime.eu', 'cindrime.online', 'www.cindrime.shop', 'cindrime.art'])
    assert.equal(dominioSecondario(h), true, h);
  for (const h of ['cindrime.eu', 'aehtra.cindrime.eu', 'mira.cindrime.eu', 'api.cindrime.eu', 'surrexi.giveme1m.it', 'aehtra.giveme1m.it', ''])
    assert.equal(dominioSecondario(h), false, h);
});
