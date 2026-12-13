import test from "node:test";
import assert from "node:assert/strict";
import {readFileSync} from 'node:fs';
test('versioni e compatibilità',()=>{
 for(const p of ['apps/gioco/assets/dati/categorie','contenuti/beachclash/manifest','contenuti/categorie','contenuti/difficolta_analisi','contenuti/manifest','gioco/version','manifest','neural/affinity-neural-meta']){
  const d=JSON.parse(readFileSync(p+'.json'));
  assert.ok(d.version,p);
  if('versione' in d) assert.equal(d.version,d.versione);
 }
});
test('archivi divisi in parti',()=>{
 for(const [p,n] of [['affinity-morph-full-v27',3],['knowledge',5]]){
 const bytes=Buffer.concat(Array.from({length:n},(_,i)=>readFileSync('data/'+p+'.p0'+(i+1)+'.json')));
 assert.ok(JSON.parse(bytes.toString()));
 }
});
