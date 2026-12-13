import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Detective salva profili vecchi e ricava il risultato dalle sole scelte', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const {id,token} = await a.giocatore('Giallo');
  for (const n of [1,2,3]) await a.R.ctx.storage.put('gc:000000'+n,
    {id:'caso-'+n, stato:'ok', colpevole:'Ada', sospettati:[{nome:'Ada'},{nome:'Eva'}]});
  async function salva(casiDetective) {
    const r = await a.chiama('/api/acc/salva',{token,corpo:{dati:{nativa:{casiDetective}}}});
    assert.equal(r.status,200);
    const c = await st.get('badge6:'+id);
    return [c?.chiusi ?? 0,c?.risolti ?? 0];
  }
  assert.deepEqual(await salva(),[0,0]);
  const vecchio = {id:'caso-3',risolto:true};
  assert.deepEqual(await salva([vecchio]),[0,0]);
  const scelte = [{id:'caso-1',accusato:'Ada'},{id:'caso-2',accusato:'Eva'}];
  assert.deepEqual(await salva(scelte),[2,1]);
  assert.deepEqual(await salva(scelte),[2,1]);
  await st.put('cfg:esito-detective:v1',{attivo:false});
  assert.deepEqual(await salva([{id:'caso-3',accusato:'Ada'}]),[2,1]);
  assert.deepEqual(await salva([vecchio]),[3,2]);
});
