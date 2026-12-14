import test from 'node:test';
import assert from 'node:assert/strict';
import dati from '../apps/gioco/assets/dati/enigmi.json' with {type:'json'};
import indice from '../apps/gioco/assets/dati/versioni_cataloghi.json' with {type:'json'};
import {leggiCatalogoBase} from '../eco/catalogo_base_5a.js';

test('Catalogo v1 e copia storica con versione esterna',()=>{
  assert.equal(dati.version,1);
  assert.equal(leggiCatalogoBase(dati,null,assert.fail),dati);
  const {version,...precedente}=dati;
  const log=[];
  assert.equal(leggiCatalogoBase(precedente,indice,m=>log.push(m)),precedente);
  assert.deepEqual(log,['enigmi.json senza version, uso versioni_cataloghi.json']);
  for(const v of [undefined,2,'1']){
    for(const registro of [{...indice,version:v},{version:1,file:{'enigmi.json':{version:v}}}])
      assert.equal(leggiCatalogoBase(precedente,registro,()=>{}),null);
  }
});

test('Una versione esplicita errata o riferimenti invalidi non sono recuperati tramite indice',()=>{
  const [primo,...resto]=dati.enigmi;
  const p=dati.percorsi;
  for(const d of [null,{},...[{version:2},{version:'1'},{versione:2},{enigmi:[]},{classicaExtra:[primo]},
    {percorsi:{...p,solo:['assente']}},{percorsi:{...p,espansioni:{prova:['assente']}}},
    ...[{forme:null},{parola:''},{indizi:['x']},{id:resto[0].id}].map(x=>({enigmi:[{...primo,...x},...resto]}))
  ].map(x=>({...dati,...x}))]){
    const log=[];
    assert.equal(leggiCatalogoBase(d,indice,m=>log.push(m)),null);
    assert.deepEqual(log,['enigmi.json incompatibile']);
  }
});

test('Il server non avvia percorsi con un catalogo incompatibile',async t=>{
  const v=dati.version;
  t.after(()=>{dati.version=v;});
  dati.version=2;
  await assert.rejects(import('../eco/percorsi.js'),/Catalogo di gioco non disponibile/);
});
