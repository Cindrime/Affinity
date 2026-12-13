import test from "node:test";
import assert from "node:assert/strict";
import {percentualeLingua,fileMotore} from '../eco/motore_lingue.js';
import {readFileSync} from 'node:fs';
test('file assente, errore temporaneo e vettori troncati',async()=>{
 const env={ASSETS:{fetch:async()=>{throw Error()}}},p='/api/motore/en/vettori.bin';
 assert.equal((await fileMotore(env,p)).status,503);
 env.ASSETS.fetch=async()=>new Response(null,{status:404});
 assert.equal((await fileMotore(env,p)).status,404);
 env.ASSETS.fetch=async()=>new Response('a\nb');
 assert.equal(await percentualeLingua(env,'en','a','b'),null);
});
test('cataloghi necessari leggibili',()=>{
 for(const file of ['eco/revisione_catalogo.json','apps/gioco/assets/dati/enigmi.json','apps/gioco/assets/dati/enigmi_lingue.json'])
   assert.ok(Object.keys(JSON.parse(readFileSync(file))).length);
});
