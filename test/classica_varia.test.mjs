// Classica varia (14/12/2026): il server accetta nei duelli Classica anche gli enigmi approvati in 6 lingue
// proposti dal telefono e conta le vittorie su di loro per lo sblocco della Classificata.
import test from 'node:test';
import assert from 'node:assert/strict';
import { scegliDuello, inPoolDuello, enigmiV2, percorsi, registraVittoria } from '../eco/percorsi.js';

test('duello Classica: un enigma v2 proposto si tiene, uno sconosciuto diventa uno dei 100 fissi', () => {
  enigmiV2.set('aehtra-9001', { id: 'aehtra-9001', parola: 'prova', indizi: ['a', 'b', 'c'] });
  try {
    assert.equal(scegliDuello(true, 'aehtra-9001', []), 'aehtra-9001');
    assert.ok(inPoolDuello(true, 'aehtra-9001'));
    assert.notEqual(scegliDuello(true, 'aehtra-9001', ['aehtra-9001']), 'aehtra-9001', 'gli esclusi restano esclusi');
    assert.ok(percorsi.classica.includes(scegliDuello(true, 'inventato', [])));
    assert.equal(scegliDuello(true, percorsi.classica[3], []), percorsi.classica[3]);
  } finally { enigmiV2.delete('aehtra-9001'); }
});

test('vittoria in Classica su un enigma v2 conta per lo sblocco', async () => {
  enigmiV2.set('aehtra-9002', { id: 'aehtra-9002', parola: 'prova2', indizi: ['a', 'b', 'c'] });
  const mappa = new Map([['percorso:u1', { solo: [...percorsi.solo], vittorie: 3, classicheRisolte: [] }]]);
  const st = { transaction: async (f) => f({ get: async (k) => mappa.get(k), put: async (k, v) => { mappa.set(k, v); } }) };
  try {
    const d = { classica: true, codice: '1234', t: 1, enigma: 'aehtra-9002', a: { id: 'u1' }, b: { id: 'u2' } };
    await registraVittoria(st, d, 'u1');
    assert.equal(mappa.get('percorso:u1').vittorie, 4);
    await registraVittoria(st, { ...d, codice: '9999' }, 'u1');
    assert.equal(mappa.get('percorso:u1').vittorie, 4, 'lo stesso enigma conta una volta sola');
  } finally { enigmiV2.delete('aehtra-9002'); }
});
