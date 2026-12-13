import test from "node:test";
import assert from "node:assert/strict";
import {crea} from './ambiente.mjs';
import {osserva} from '../eco/registro6.js';
test('registro limitato e privato',async()=>{
 const a=crea();
 const r=new Request('https://x/api/acc/x?nome=privato');
 for(let i=0;i<101;i++) await osserva(r,a.env,null,()=>new Response('privato',{status:503}));
 await assert.rejects(osserva(r,a.env,null,()=>{throw Error('privato')}));
 const path='/api/admin/errori';
 assert.equal((await a.chiama(path)).status,403);
 const {j}=await a.chiama(path+'?k=segreto-di-prova');
 assert.equal(j.errori.length,100);
 assert.equal(j.errori[0].stato,500);
 assert.doesNotMatch(JSON.stringify(j),/privato|segreto/);
});
