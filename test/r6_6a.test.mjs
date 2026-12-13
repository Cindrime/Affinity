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
