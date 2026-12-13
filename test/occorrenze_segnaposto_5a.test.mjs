import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';

// La chiave è la frase italiana. L'ordine può cambiare, il numero di occorrenze va controllato.
const campi=s=>(s.match(/\{[\p{L}\d_]+\}/gu)??[]).sort();
const lingue=['de','en','es','fr','pt'];
const cataloghi=lingue.map(l=>JSON.parse(readFileSync(new URL('../apps/gioco/assets/lingue/'+l+'.json',import.meta.url),'utf8')));
// «@meta» (versione del catalogo, #395) non è una frase da tradurre.
const chiavi=new Set(cataloghi.flatMap(Object.keys).filter(k=>!k.startsWith('@')));

test('Il confronto tollera il riordino e rileva ripetizioni e aggiunte',()=>{
  assert.deepEqual(campi('{n} {nome}'),campi('{nome} {n}'));
  assert.notDeepEqual(campi('{n} {nome}'),campi('{n} {nome} {nome}'));
  assert.notDeepEqual(campi('Fine'),campi('Fine {n}'));
});

for(const [i,l] of lingue.entries()) test('Occorrenze rispetto all’italiano · '+l,()=>{
  const errori=[];
  for(const k of chiavi){
    const attesi=campi(k),trovati=campi(cataloghi[i][k]??'');
    if(attesi.join()===trovati.join()) continue;
    // Eccezioni puntuali documentate. Una correzione può passare senza aggiornare la lista.
    if(k==='Bearer {token}' && cataloghi[i][k]==='') continue;
    if(l==='de' && k==="Preso! {nome} era l'impostore. Ora può salvarsi indovinando la parola." &&
      trovati.join()==='{nome},{nome}') continue;
    errori.push({k,attesi,trovati});
  }
  assert.ok(chiavi.size>0);
  assert.deepEqual(errori,[]);
});
