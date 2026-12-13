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

const asset = file => JSON.parse(readFileSync(
  new URL('../apps/gioco/assets/' + file, import.meta.url), 'utf8'));

test('il catalogo coach mantiene situazioni e interfaccia', () => {
  const coach = asset('dati/coach_frasi.json');
  assert.equal(coach.version, 1);
  assert.ok(Object.keys(coach.situazioni).length);
  assert.ok(Object.keys(coach.interfaccia).length);
});

for (const lingua of ['de', 'en', 'es', 'fr', 'pt']) {
  test('metadati separati dai testi ' + lingua, () => {
    const testi = asset('lingue/' + lingua + '.json');
    assert.deepEqual(testi['@meta'], {version: 1, lingua});
    assert.ok(Object.keys(testi).some(k => !k.startsWith('@')));
    for (const [chiave, testo] of Object.entries(testi)) {
      if (!chiave.startsWith('@')) assert.equal(typeof testo, 'string', chiave);
    }
  });
}

test('indice dei cinque cataloghi condivisi e formati storici', () => {
  const indice = asset('dati/versioni_cataloghi.json');
  assert.equal(indice.version, 1);
  const attesi = ['enigmi', 'enigmi_lingue', 'plurali', 'sinonimi', 'temi'];
  assert.deepEqual(Object.keys(indice.file).sort(), attesi.map(n => n + '.json'));
  for (const [nome, voce] of Object.entries(indice.file)) {
    assert.equal(voce.version, 1, nome);
    const dati = asset('dati/' + nome);
    assert.equal(Array.isArray(dati), nome === 'plurali.json', nome);
    assert.ok(Object.keys(dati).length > 0, nome);
    if (Object.hasOwn(dati, 'version')) assert.equal(dati.version, voce.version);
  }
});
