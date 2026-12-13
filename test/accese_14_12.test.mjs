import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {accendiUnaVoltaD, ACCESE_14_12_D, INTERRUTTORI} from '../eco/interruttori.js';

test('gruppo Codex 14/12: le funzioni nuove si accendono una volta, manutenzione e versione minima restano spente', async () => {
  const a = crea(), st = a.U.ctx.storage;
  await accendiUnaVoltaD(st, 'utenti');
  for (const id of ACCESE_14_12_D) {
    const v = INTERRUTTORI.find((x) => x.id === id);
    assert.ok(v, id);
    assert.equal((await st.get(v.chiave))?.attivo, true, id);
  }
  for (const id of ['manutenzione', 'versione-minima', 'sola-lettura']) {
    const v = INTERRUTTORI.find((x) => x.id === id);
    assert.notEqual((await st.get(v.chiave))?.attivo, true, id);
  }
  // spenta dal pannello dopo l'accensione: non si riaccende da sola
  await st.put('cfg:bentornato', {...(await st.get('cfg:bentornato')), attivo: false});
  await accendiUnaVoltaD(st, 'utenti');
  assert.equal((await st.get('cfg:bentornato')).attivo, false);
});
