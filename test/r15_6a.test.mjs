import test from "node:test";
import assert from "node:assert/strict";
import d from './esempi6.json' with {type:'json'};
import {storage} from './ambiente.mjs';
import {contaEventi,riepilogo} from '../eco/imbuto.js';
test('giocatore finto e ritorno',async()=>{
 const st=storage(),ora=Date.parse('2026-12-13T12:00Z');
 await contaEventi(st,d.eventi,ora);
 const r=await riepilogo(st,7,ora);
 assert.deepEqual(r.totale,{inst:1,gioc:1,trov:1,g2:1,g7:0,web:0});
 assert.equal(d.version,1);
 assert.equal(d.badge.partyVinte,5);
 assert.equal(d.regole.campi['serie.minima'],3);
});
