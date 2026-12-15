import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {elenco} from '../tool/interruttori_6b.mjs';

test('Guida 5B · il Diario del giovedì indica stato iniziale e percorso nel pannello', () => {
  const voci = elenco().interruttori.filter(v => v.nome === 'diario-giovedi');
  assert.equal(voci.length, 1);
  const [voce] = voci;
  assert.equal(voce.valore, true);
  assert.equal(voce.dove, 'Admin > Impostazioni > Interruttori > Contenuti e Surrexi > Diario di Surrexi anche il giovedì');
  assert.equal(voce.file, 'eco/interruttori.js');
  const fonte = readFileSync(new URL('../eco/interruttori.js', import.meta.url), 'utf8');
  assert.match(fonte.split('\n')[voce.riga - 1], /id: "diario-giovedi"/);
});
