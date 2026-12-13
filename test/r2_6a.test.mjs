import test from "node:test";
import assert from "node:assert/strict";
import {crea} from './ambiente.mjs';
import {salute} from '../eco/salute.js';
test('salute senza dettagli privati',async()=>{
 const a=crea();
 await a.U.ctx.storage.put('cfg:eco',{scritture:true,audit:['privato']});
 const {j,status}=await a.chiama('/salute');
 assert.equal(status,200);
 assert.equal(j.version,1);
 assert.ok(j.attivi.includes('economia'));
 assert.doesNotMatch(JSON.stringify(j),/privato|segreto/);
 assert.equal((await a.chiama('/salute',{metodo:'POST'})).status,405);
 assert.equal((await salute(new Request('https://x/salute'),{})).status,503);
});
