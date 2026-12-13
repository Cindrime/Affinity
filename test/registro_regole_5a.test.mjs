import test from 'node:test';
import assert from 'node:assert/strict';
import {crea,storage} from './ambiente.mjs';
import {Aspetto} from '../eco/aspetto.js';
import {salvaRegole,leggiRegistro} from '../eco/registro_regole.js';

test('registro protetto, variazioni effettive e nessun dato libero',async()=>{
  const d=new Aspetto({storage:storage()},{});
  const a=crea({ASPETTO:{idFromName:()=>1,get:()=>d}});
  const path='/api/admin/registro-regole';
  assert.equal((await a.chiama(path)).status,403);
  for(const attivo of [true,true,false]){
    const r=await a.chiama('/api/acc/admin-fasce',{intestazioni:{'x-admin':a.env.AFFINITY_TOKEN},corpo:{attivo,chi:'privato'}});
    assert.equal(r.status,200);
  }
  await d.fetch(new Request('https://x/regole-nuovi',{method:'POST',body:JSON.stringify({version:1,campi:{'serie.minima':7}})}));
  const {j}=await a.chiama(path+'?k='+a.env.AFFINITY_TOKEN);
  assert.equal(j.voci.length,3);
  assert.deepEqual(j.voci.filter(x=>x.regola==='fasce.attivo').map(x=>[x.da,x.a]),[[true,false],[false,true]]);
  assert.ok(j.voci.some(x=>x.regola==='regole.serie.minima' && x.da===2 && x.a===7));
  assert.doesNotMatch(JSON.stringify(j),/privato|segreto/);
});
test('massimo cento variazioni e niente note',async()=>{
  const st=storage();
  for(let i=1;i<=110;i++) await st.transaction(tx=>salvaRegole(tx,'cfg',{n:i,nota:'privato'},'demo',{n:0}));
  const righe=await leggiRegistro(st);
  assert.equal(righe.length,100);
  assert.equal(righe[0].a,110);
  assert.doesNotMatch(JSON.stringify(righe),/privato/);
});
