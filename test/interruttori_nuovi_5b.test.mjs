import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {elenco} from '../tool/interruttori_6b.mjs';

test('Guida 5B · i tre nuovi comandi rimandano alla sezione e alla riga del registro', () => {
  const {interruttori} = elenco();
  const righe = readFileSync(new URL('../eco/interruttori.js', import.meta.url), 'utf8').split('\n');
  for (const [nome, sezione] of [
    ['premi-stagione', 'Monete, guadagni e pubblicità'],
    ['ritorno-push', 'Nuovi giocatori e serie'],
    ['import-json', 'Contenuti e Surrexi'],
  ]) {
    const voci = interruttori.filter(x => x.nome === nome);
    assert.equal(voci.length, 1, nome);
    const [v] = voci;
    assert.equal(v.valore, true, nome);
    assert.ok(v.dove.includes('Interruttori > ' + sezione + ' > '), nome);
    assert.equal(v.file, 'eco/interruttori.js');
    assert.ok(righe[v.riga - 1].includes('id: "' + nome + '"'), nome);
  }
});
