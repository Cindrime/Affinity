import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {PRODOTTI_APPSTORE, stagioneDi} from '../eco/config.js';

const app = readFileSync(new URL('../apps/gioco/lib/servizi/lingua.dart',import.meta.url),'utf8');
const istante = new Date('2026-12-13T17:05:00Z');
const prezzo = PRODOTTI_APPSTORE.monete_3300.euro;
const importo = Number(prezzo.replace('€','').replace(',','.'));
const casi = [
  ['it-IT','13/12/26','17:05','12.345,67','2,99 €'],
  ['en-US','12/13/26','5:05 PM','12,345.67','€2.99'],
  ['es-ES','13/12/26','17:05','12.345,67','2,99 €'],
  ['fr-FR','13/12/2026','17:05','12 345,67','2,99 €'],
  ['de-DE','13.12.26','17:05','12.345,67','2,99 €'],
  ['pt-BR','13/12/2026','17:05','12.345,67','€ 2,99']
];
const spazi = s => s.replace(/\s/g,' ');
for (const [l,data,ora,numero,valuta] of casi) {
  test('Formati di riferimento e prezzi server · '+l,()=>{
    assert.equal(istante.toLocaleDateString(l,{dateStyle:'short',timeZone:'UTC'}),data);
    assert.equal(spazi(istante.toLocaleTimeString(l,{timeStyle:'short',timeZone:'UTC'})),ora);
    assert.equal((12345.67).toLocaleString(l),numero);
    assert.equal(spazi(importo.toLocaleString(l,{style:'currency',currency:'EUR'})),valuta);
    assert.equal(stagioneDi(istante.getTime()).n,1);
  });
}
test('Testo Dart · separatori coerenti con i sei esempi',()=>{
  assert.ok(app.includes("'en' => ',', 'fr' => ' ', _ => '.'"));
  assert.ok(app.includes("codice.value == 'en' ? s : s.replaceAll('.', ',')"));
});
