import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {enigmi} from '../eco/percorsi.js';
const link='/e/'+enigmi.keys().next().value+'?formato=json&avvio=1&ospite=1';
test('la sfida diretta richiede un primo avvio ospite con link valido',async()=>{
  const a=crea();
  const salta=async (url,token)=>(await a.chiama(url,{token})).j.saltaIntroduzione;
  assert.equal(await salta(link),false);
  assert.equal((await a.chiama('/api/admin/sfida-diretta')).status,403);
  const r=await a.U.fetch(new Request('https://affinity.test/api/admin/sfida-diretta?k=segreto-di-prova',
    {method:'POST',headers:{origin:'https://affinity.test'},body:new URLSearchParams({attivo:'1'})}));
  assert.equal(r.status,303);
  assert.equal(await salta(link),true);
  assert.equal(await salta(link,(await a.giocatore('luce')).token),false);
  for(const url of [link+'&scade=1600000000000',link+'&scade=no',link+'&giocato=1',
    link.replace('avvio=1','avvio=0'),link.replace('ospite=1','ospite=0'),link.replace('/e/','/e/!!!'),link+'&avvio=1'])
    assert.equal(await salta(url),false,url);
  assert.deepEqual((await a.chiama(link,{intestazioni:{'accept-language':'pt-BR'}})).j,
    {version:1,saltaIntroduzione:true,lingua:'pt'});
});
