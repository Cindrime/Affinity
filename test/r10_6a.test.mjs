import test from "node:test";
import assert from "node:assert/strict";
import {readFileSync} from 'node:fs';
test('orario invernale e promemoria nelle cinque traduzioni',()=>{
 const ora=z=>new Intl.DateTimeFormat('it',{hour:'2-digit',hourCycle:'h23',timeZone:z}).format(new Date('2026-01-15T20:00Z'));
 assert.deepEqual(['Europe/Rome','America/New_York','Asia/Tokyo'].map(ora),['21','15','05']);
 const key='Il Daily di oggi ti aspetta: una parola nuova scelta da Surrexi.';
 for(const l of ['en','es','fr','de','pt']){
   const t=JSON.parse(readFileSync('apps/gioco/assets/lingue/'+l+'.json'))[key];
   assert.ok(t?.includes('Daily'),l);
 }
});
