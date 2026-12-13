import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import worker from '../eco/worker_avventure.js';

const percorsi=['profilo','classifica','salva','amici','amico-aggiungi','attivita-amici',
  'profilo-pubblico','tornei','torneo-stato','torneo-preventivo','torneo-mossa',
  'economia','movimento','serale','qualificazione-iscriviti'];
for (const percorso of percorsi) test('Input locale · '+percorso,async t=>{
  const stati=[];
  for(const body of ['{','{}',JSON.stringify({nome:42,tipo:[],id:false,codice:[],dati:17,fascia:false,voce:3,capienza:{},nick:[],monete:'test'})]){
    const a=crea(), g=await a.giocatore('utentefinto');
    await a.U.ctx.storage.put('cfg:eco',{scritture:true});
    const richiesta=new Request('https://affinity.test/api/acc/'+percorso,{
      method:'POST',headers:{authorization:'Bearer '+g.token,'content-type':'application/json'},body});
    const r=await worker.fetch(richiesta,a.env,{waitUntil(){}});
    stati.push(r.status);
  }
  t.diagnostic(percorso+' '+stati.join(' '));
  assert.ok(stati.every(x=>x>=200 && x<500));
});
