import test from 'node:test';
import assert from 'node:assert/strict';
import worker from '../eco/worker_avventure.js';
import {crea} from './ambiente.mjs';

test('Stato protetto e solo aggregati anche con più pagine',async()=>{
  const a=crea();
  const apri=(q='')=>worker.fetch(new Request('https://affinity.test/api/admin/stato'+q),a.env,{waitUntil(){}});
  assert.equal((await apri()).status,403);
  assert.equal((await a.chiama('/api/acc/admin-stato-5a')).status,403);
  const chiave='?k='+a.env.AFFINITY_TOKEN;
  assert.equal((await apri(chiave)).status,503);
  const st=a.U.ctx.storage;
  for(let i=0;i<501;i++) await st.put('u:'+i,{nick:'Riservato'});
  await st.put('cfg:eco',{scritture:true});
  await a.R.ctx.storage.put('err:1',{ultimo:new Date().toISOString(),dove:'Riservato'});
  await a.R.ctx.storage.put('err:2',{ultimo:'2020-01-01'});
  const buono={quando:new Date(Date.now()-600000).toISOString(),chiavi:{utenti:1},pezzi:{raccolta:0}};
  a.env.ARCHIVIO={idFromName:()=>1,get:()=>({fetch:()=>Response.json({backup:[
    {...buono,quando:new Date().toISOString(),errori:['Riservato']},buono]})})};
  const r=await apri(chiave);
  assert.equal(r.status,200);
  assert.match(r.headers.get('cache-control'),/no-store/);
  const html=await r.text();
  assert.doesNotMatch(html,/Riservato|segreto-di-prova/);
  assert.deepEqual([...html.matchAll(/<dd>(\d+)<\/dd>/g)].map(m=>+m[1]),[501,1,1,10]);
});
