import test from "node:test";
import assert from "node:assert/strict";
import {valido} from '../eco/nomi6.js';
import {crea} from './ambiente.mjs';
test('nomi in sei lingue, emoji e caratteri invisibili',async()=>{
 for(const s of ['cazzo','fuck','mierda','connard','Scheiße','caralho','a\u200bb','\u200d','a'.repeat(25)]) assert.equal(valido(s),false,s);
 for(const s of ['🌟'.repeat(24),'Léa','👩‍🚀','Renée']) assert.ok(valido(s));
 const a=crea(),{token}=await a.giocatore('stella');
 assert.equal((await a.chiama('/api/acc/profilo',{token,corpo:{nome:'a\u200bb'}})).status,400);
});

test('Eccezioni esatte solo da admin, revocabili e senza caratteri nascosti',async()=>{
 const a=crea(), {token}=await a.giocatore('stella'), admin=await a.giocatore('capo',{admin:true});
 const url='/api/gestione/eccezioni-nomi', nome='Andrea Porra';
 const cambia=nome=>a.chiama('/api/acc/profilo',{token,corpo:{nome}});
 const salva=(nomi,t=admin.token)=>a.chiama(url,{token:t,corpo:{nomi}});
 assert.equal((await cambia(nome)).status,400);
 assert.equal((await salva([nome],token)).status,403);
 assert.equal((await salva(['Andrea\u200b Porra'])).status,400);
 assert.equal((await salva(['porra'])).status,400);
 assert.equal((await salva([nome])).status,200);
 assert.deepEqual((await a.chiama(url,{token:admin.token})).j.nomi,['andrea porra']);
 assert.equal((await cambia('ANDREA PORRA')).status,200);
 assert.equal((await cambia(nome+' fuck')).status,400);
 assert.equal((await salva([])).status,200);
 assert.equal((await cambia(nome)).status,400);
});
