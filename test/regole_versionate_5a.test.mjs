import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {leggiRegola} from '../eco/regole_versionate_5a.js';

const casi = {
  badge_6a: [{version:1, attivo:false, livelli:[], temi:{}, speciali:{}}, {temi:{party:null}}],
  eventi_5a: [{versione:1, attivo:false, eventi:[]}, {eventi:[null]}],
  nuovi: [{version:1, campi:{}}, {campi:{prova:['Prova',10,1,5]}}],
  sfida_diretta: [{version:1, attivo:false}, {attivo:'true'}],
  temi_feste_lingue: [{version:1, lingue:{}}, {lingue:{it:{natale:42}}}]
};

for (const [nome, [ripiego, errore]] of Object.entries(casi)) {
  test(nome + ' conserva i dati validi e isola gli errori di versione e struttura', () => {
    const dati = JSON.parse(readFileSync(new URL('../eco/' + nome + '.json', import.meta.url)));
    const atteso = structuredClone(dati);
    if (nome === 'eventi_5a') delete atteso.version;
    assert.deepEqual(leggiRegola(nome, dati, assert.fail), atteso);
    const {version, ...senza} = dati;
    assert.equal(version, 1);
    for (const input of [null, [], senza, {...dati, version:2}, {...dati, version:'1'}, {...dati, ...errore}]) {
      const log = [];
      assert.deepEqual(leggiRegola(nome, input, s => log.push(s)), ripiego);
      assert.deepEqual(log, [nome + '.json incompatibile, uso i valori di riserva']);
    }
  });
}
