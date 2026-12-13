import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Codici di risposta per la stessa condizione',async t=>{
  const a=crea(),{token}=await a.giocatore('sintetico');
  for(const [gruppo,vie,corpo,credenziale] of [
    ['ospite',['profilo','amici','classifica','tornei'],{},undefined],
    ['profilo assente',['profilo-pubblico','amico-aggiungi'],{nick:'altro',codice:'INESISTENTE'},token],
    ['torneo assente',['torneo-stato','torneo-risultato','torneo-mossa'],{id:'nonpresente'},token],
    ['campi mancanti',['registra','entra','recupera'],{},undefined],
    ['utente ordinario',['admin-fasce','admin-interruttori'],{},token]
  ]){
    const stati=[];
    for(const via of vie) stati.push((await a.chiama('/api/acc/'+via,{token:credenziale,corpo})).status);
    const attesi={"ospite":401,"profilo assente":404,"torneo assente":404,"utente ordinario":403};
    assert.deepEqual(stati,gruppo==="campi mancanti"?[400,401,501]:vie.map(()=>attesi[gruppo]),gruppo);
    t.diagnostic([gruppo,...stati].join(' '));
  }
});
