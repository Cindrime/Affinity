import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Detective verifica su Raccolta prima di incrementare i badge', async () => {
  const a = crea(), st = a.U.ctx.storage, rac = a.R.ctx.storage;
  const {id,token} = await a.giocatore('Indagine');
  const caso = {id:'caso-1',stato:'ok',colpevole:'Ada',sospettati:[{nome:'Ada'},{nome:'Eva'},{nome:'Leo'}]};
  await rac.put('gc:0000001',caso);
  const salva = async (...casiDetective) => {
    const r = await a.chiama('/api/acc/salva',{token,corpo:{dati:{nativa:{casiDetective}}}});
    assert.equal(r.status,200);
    const c = await st.get('badge6:'+id);
    return [c.chiusi ?? 0,c.risolti ?? 0];
  };
  const ok = {id:caso.id,accusato:'Ada',risolto:true};
  assert.deepEqual(await salva({...ok,id:'caso-99'}, {...ok,accusato:'Eva'},
    {...ok,accusato:'Nessuno',risolto:false}, {id:caso.id,risolto:true}),[0,0]);
  await rac.put('gc:0000001',{...caso,stato:'revisione'});
  assert.deepEqual(await salva(ok),[0,0]);
  await rac.put('gc:0000001',caso);
  assert.deepEqual(await salva(ok,ok),[1,1]);
  assert.deepEqual(await salva(ok),[1,1]);
  await rac.put('gc:0000002',{...caso,id:'caso-2'});
  assert.deepEqual(await salva({id:'caso-2',accusato:'Eva',risolto:false}),[2,1]);
  assert.deepEqual(await salva({...ok,id:'caso-2'}),[2,1]);
  await rac.put('gc:0000003',{id:'caso-3',stato:'ok',tipo:'mistero',spiegazioni:[
    {testo:'Neve',vera:true},{testo:'Sole',vera:false},{testo:'Vento',vera:false}]});
  assert.deepEqual(await salva({id:'caso-3',accusato:'Neve',risolto:true}),[3,2]);
});
