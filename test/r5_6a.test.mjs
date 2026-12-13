import test from "node:test";
import assert from "node:assert/strict";
import {crea} from './ambiente.mjs';
const pubbliche=['/api/diario','/api/difficolta','/api/difficolta?dettagli=1','/api/evento','/api/versione','/api/enigma-settimana','/api/mappa','/api/categorie?leggero=1','/api/casi-lingue','/api/acc/config','/api/affinita/disponibilita','/api/daily','/api/daily/archivio','/api/enigmi','/api/catalogo-modifiche','/api/casi','/api/pubblicita'];
function controlla(x){
 if(!x||typeof x!=='object') return;
 for(const [k,v] of Object.entries(x)){
   assert.doesNotMatch(k,/^(e[-_]?mail|.*token|uid|user_?id|id_?(utente|interno|giocatore)|password|salt|hash)$/i);
   controlla(v);
 }
}
test('rotte pubbliche senza dati account',async()=>{
 const a=crea({ASSETS:{fetch:async()=>Response.json({tassonomia:{},casi:[]})}}), {token,id}=await a.giocatore('privato');
 for(const path of pubbliche){
   const {j,status}=await a.chiama(path);
   assert.equal(status,200,path);
   assert.ok(j,path);
   controlla(j);
   for(const valore of [token,id,'privato@prova.it']) assert.ok(!JSON.stringify(j).includes(valore),path);
 }
 for(const k of ['email','pushToken','idInterno']) assert.throws(()=>controlla([{[k]:'x'}]));
});
