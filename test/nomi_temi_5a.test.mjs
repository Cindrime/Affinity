import test from 'node:test';
import assert from 'node:assert/strict';
import {leggiNomiTemi} from '../eco/nomi_temi_5a.js';
import catalogo from '../eco/temi_settimanali_lingue.json' with {type:'json'};
import {TEMI, nomeTemaSettimana} from '../eco/tema_settimana.js';

const ids=Object.keys(TEMI);

test('I 96 nomi restano identici e version non diventa una lingua',()=>{
  const {version,...attesi}=catalogo;
  const nomi=leggiNomiTemi(catalogo,ids,assert.fail);
  assert.deepEqual(nomi,attesi);
  assert.equal(Object.values(nomi).flatMap(Object.values).length,96);
  for (const id of ids) {
    const tema={id,...TEMI[id]};
    assert.equal(nomeTemaSettimana(tema,'version'),attesi.it[id]);
  }
});

test('Formato assente o incompatibile usa Daily e un solo avviso senza contenuti',()=>{
  for(const dati of [null,{},...['1',0,2,null,undefined].map(version=>({...catalogo,version}))]) {
    const log=[];
    const nomi=leggiNomiTemi(dati,ids,(...args)=>log.push(args));
    assert.deepEqual(log,[['temi_settimanali_lingue.json incompatibile o incompleto']]);
    assert.ok(Object.values(nomi).flatMap(Object.values).every(nome=>nome==='Daily'));
  }
});

test('Una traduzione mancante non oscura le altre lingue o gli altri temi',()=>{
  const copia=structuredClone(catalogo);
  copia.it.mare=null;
  copia.de.mare='  ';
  copia.es.sport=42;
  delete copia.fr;
  const log=[];
  const nomi=leggiNomiTemi(copia,ids,x=>log.push(x));
  assert.equal(log.length,1);
  assert.equal(nomi.de.mare,'Daily');
  assert.equal(nomi.en.mare,catalogo.en.mare);
  assert.equal(nomi.es.sport,catalogo.it.sport);
  assert.equal(nomi.fr.natale,catalogo.it.natale);
  assert.deepEqual(nomi.pt,catalogo.pt);
});
