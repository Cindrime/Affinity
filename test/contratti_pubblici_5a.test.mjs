import {test} from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

const contratti={
  'enigmi':'enigmi n scartati totale',
  'categorie':'conteggi parole proposte senzaCategoria tassonomia', // con categorie.json versionato (#265)
  'casi':'casi',
  'casi-lingue':'casi file salvate',
  'versione':'versione',
  'evento':'evento',
  'diario':'lingua linguaDa pagine questa',
  'daily':'enigma giorno temaSettimana',
  'daily/archivio':'giorni oggi',
  'catalogo-modifiche':'corretti portate sospesi tolti',
  'enigma-settimana':'enigma',
  'difficolta':'parole partenza quando',
  'affinita/disponibilita':'privata',
  'eventi':'eventi versione',
  'mappa':'parole settimana soglia',
};

for(const [nome,campi] of Object.entries(contratti)){
  test('Contratto GET /api/'+nome, async t=>{
    t.mock.method(globalThis,'fetch',async()=>{throw Error('Rete disattivata')});
    const a=crea();
    await a.enigmi(4);
    const r=await a.chiama('/api/'+nome);
    assert.equal(r.status,200);
    assert.deepEqual(Object.keys(r.j).sort(),campi.split(' '));
  });
}
