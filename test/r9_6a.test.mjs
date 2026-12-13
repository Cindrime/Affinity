import test from "node:test";
import assert from "node:assert/strict";
import {piuGiorni} from '../eco/imbuto.js';
test('date civili Daily e cambio fuso',()=>{
 const giorno=(fuso,t)=>new Intl.DateTimeFormat('sv-SE',{timeZone:fuso}).format(new Date(t));
 const t='2026-03-29T22:00:00Z';
 assert.equal(giorno('Europe/Rome',t),'2026-03-30');
 assert.equal(giorno('Europe/Rome',Date.parse(t)-1),'2026-03-29');
 assert.equal(giorno('America/New_York',t),'2026-03-29');
 assert.equal(piuGiorni('2026-03-29',2),'2026-03-31');
 assert.equal(piuGiorni('2026-10-25',1),'2026-10-26');
});
