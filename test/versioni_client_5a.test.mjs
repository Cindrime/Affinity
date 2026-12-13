import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

for (const nome of ['categorie', 'stagioni']) {
  test(nome + ' usa il formato v1 atteso dal client', () => {
    const file = new URL('../apps/gioco/assets/dati/' + nome + '.json', import.meta.url);
    const dati = JSON.parse(readFileSync(file, 'utf8'));
    assert.equal(dati.version, 1);
    if (nome === 'categorie') {
      assert.equal(dati.versione, dati.version);
      assert.ok(Object.keys(dati.tassonomia).length);
      assert.ok(Object.keys(dati.parole).length);
    } else {
      assert.ok(Number.isInteger(dati.giorni) && dati.giorni > 0);
      assert.ok(Array.isArray(dati.stagioni) && dati.stagioni.length);
    }
  });
}
