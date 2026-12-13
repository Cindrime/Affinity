import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {INTERRUTTORI} from '../eco/interruttori.js';

test('stagioni chiuse in ordine, solo primi dieci visibili, pagina vuota oltre la fine', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const v = INTERRUTTORI.find(x=>x.id==='archivio-stagioni');
  const leggi = async (pagina=1) => (await a.chiama('/api/stagioni?limite=1&pagina='+pagina)).j;
  assert.equal(v.predefinito,false);
  await st.put('sgChiusa:2026-10',true);
  assert.deepEqual(await leggi(),{stagioni:[],totale:0});
  await st.put(v.chiave,{[v.campo]:true});
  await st.delete('sgChiusa:2026-10');
  assert.deepEqual(await leggi(),{stagioni:[],totale:0});
  for (const mese of ['10','11','12']) await st.put('sgChiusa:2026-'+mese,true);
  await st.put('sgChiusa:2026-09',false);
  for (let i=0;i<14;i++) {
    await st.put('pm:2026-11:'+i,i);
    if (i!==13) await st.put('u:'+i,{nick:'nome'+i,bloccato:i===12,email:'riservato'});
  }
  const r = await leggi();
  assert.equal(r.totale,2);
  assert.equal(r.stagioni[0].mese,'2026-11');
  assert.deepEqual(r.stagioni[0].primi,Array.from({length:10},(_,i)=>({pos:i+1,nick:'nome'+(11-i),punti:11-i})));
  assert.deepEqual(await leggi(2),{stagioni:[{mese:'2026-10',primi:[]}],totale:2});
  assert.deepEqual(await leggi(3),{stagioni:[],totale:2});
  for (const q of ['limite=6','pagina=0','pagina=-1']) assert.equal((await a.chiama('/api/stagioni?'+q)).status,400);
});
