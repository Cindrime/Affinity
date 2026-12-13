import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {archivioPartite} from '../eco/archivio_partite_5a.js';

test('Anteprima, conferma, doppio clic, ripristino senza sovrascrittura',async()=>{
  const a=crea(), st=a.R.ctx.storage, path='/api/admin/archivio-partite?k='+a.env.AFFINITY_TOKEN;
  const evento={tipo:'partita',ricevuto:'2020-02-03T00:00:00Z',parola:'città'};
  const recente={...evento,ricevuto:new Date().toISOString()};
  await st.put({'e:000000001':evento,'e:000000002':recente,'e:000000003':{...evento,tipo:'altro'}});
  const prima=await st.list();
  assert.equal((await a.chiama('/api/admin/archivio-partite')).status,403);
  const anteprima=await a.chiama(path+'&json');
  assert.equal(anteprima.j.partite,1);
  assert.equal(anteprima.j.byte,Buffer.byteLength(JSON.stringify(evento)));
  assert.deepEqual(await st.list(),prima);
  const origin='https://affinity.test';
  const invia=(vista='',conferma='si',origine=origin)=>archivioPartite(new Request(origin+path+vista,{
    method:'POST',headers:{origin:origine},body:new URLSearchParams('id=000000001&id=000000002&id=000000003&conferma='+conferma)
  }),st,a.env.AFFINITY_TOKEN);
  assert.equal((await invia('','no')).status,400);
  assert.equal((await invia('','si','https://altro.test')).status,403);
  assert.deepEqual(await st.list(),prima);
  await Promise.all([invia(),invia()]);
  assert.equal(await st.get('e:000000001'),undefined);
  assert.deepEqual(await st.get('e:000000002'),recente);
  assert.deepEqual(await st.get('e:000000003'),prima.get('e:000000003'));
  const vista='&vista=archivio';
  assert.equal((await a.chiama(path+vista+'&json')).j.partite,1);
  await st.put('e:000000001',recente);
  await invia(vista);
  assert.deepEqual(await st.get('e:000000001'),recente);
  await st.delete('e:000000001');
  await invia(vista);
  assert.deepEqual(await st.list(),prima);
});
