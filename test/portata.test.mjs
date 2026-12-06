import test from 'node:test';
import assert from 'node:assert/strict';
import {enigmi, percorsi, internazionale, scegliDuello} from '../eco/percorsi.js';

test('senza etichetta un enigma vale come internazionale', () => {
  assert.equal(internazionale({id:'x'}), true);
  assert.equal(internazionale({id:'x', portata:'internazionale'}), true);
  assert.equal(internazionale({id:'x', portata:'it'}), false);
  assert.equal(internazionale('id-che-non-esiste'), true);
});

test('il duello non sceglie un enigma di una lingua sola', () => {
  const id = percorsi.classica[0], e = enigmi.get(id), prima = e.portata;
  e.portata = 'it';
  try {
    for (let i = 0; i < 200; i++) assert.notEqual(scegliDuello(true, null), id);
    assert.notEqual(scegliDuello(true, id), id, 'anche se lo propone il giocatore');
  } finally { if (prima === undefined) delete e.portata; else e.portata = prima; }
});
