import test from 'node:test';
import assert from 'node:assert/strict';
import {crea,storage} from './ambiente.mjs';
import {Aspetto} from '../eco/aspetto.js';
import {valori,verifica,quadro} from '../eco/nuovi.js';
import dati from '../eco/nuovi.json' with {type:'json'};

test('regole mancanti, estremi e valori errati',()=>{
  assert.deepEqual(Object.values(valori()),[2,17,2,3,0,0]);
  for(const [k,[,base,min,max]] of Object.entries(dati.campi)){
    for(const v of [min,max,min-1,max+1,1.5,null]){
      assert.equal(verifica({version:1,campi:{[k]:v}}),v===min||v===max);
      if(v!==min&&v!==max) assert.equal(valori({[k]:{valore:v}})[k],base);
    }
  }
});
test('solo conteggi delle coorti recenti, salti esclusi',()=>{
  const s=quadro({oggi:'2026-12-10',righe:[{giorno:'2026-12-10',inst:2,introV:1,introX:1,nick:'privato'},
    {giorno:'2026-12-04',inst:4,g2Pronto:true,g2:3,introS:1},{giorno:'2026-12-03',inst:10}]});
  assert.match(s,/Oggi 2 .*giorni 6 .*terminata 2 .*dopo 3 su 4/);
  assert.ok(!s.includes('privato'));
});
test('admin modifica il manifesto, senza token accesso negato',async()=>{
  const d=new Aspetto({storage:storage()},{}), a=crea({ASPETTO:{idFromName:()=>1,get:()=>d}});
  const path='/api/admin/nuovi';
  assert.equal((await a.chiama(path)).status,403);
  const u=path+'?k=segreto-di-prova&json';
  const {pannello}=await import('../eco/nuovi.js');
  const salva=v=>pannello(new Request('https://affinity.test'+u,{method:'POST',headers:{origin:'https://affinity.test'},body:new URLSearchParams({'serie.minima':v})}),a.env,a.env.AFFINITY_TOKEN);
  assert.equal((await salva('0')).status,400);
  assert.equal((await salva('5')).status,303);
  assert.equal((await a.chiama(u)).j.campi['serie.minima'],5);
});
