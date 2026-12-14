import test from 'node:test';
import assert from 'node:assert/strict';
import nomi from '../eco/nomi6.json' with {type:'json'};
import pulizia from '../eco/pulizia_5a.json' with {type:'json'};
import {leggiNomi,leggiPulizia} from '../eco/regole_profilo_5a.js';

test('Versione e formato incompatibili: ripiego v1 e avviso senza dati',()=>{
  for(const [d,leggi,nome,errori] of [
    [nomi,leggiNomi,'nomi6',[{massimo:25},{massimo:0},{massimo:1.5},{vietate:null},
      ...[[],[' '],['MAIUSCOLO'],[1]].map(it=>({vietate:{...nomi.vietate,it}}))]],
    [pulizia,leggiPulizia,'pulizia_5a',[{attiva:1},{minutiInviti:2},{minutiInviti:'3'},
      {giorniImpronteSessione:0},{giorniImpronteSessione:Number.MAX_SAFE_INTEGER}]]
  ]){
    assert.equal(leggi(d,assert.fail),d);
    for(const x of [null,{},...[{version:'1'},{version:2},{version:undefined},...errori].map(e=>({...d,...e}))]){
      const log=[];
      assert.deepEqual(leggi(x,m=>log.push(m)),d);
      assert.deepEqual(log,[nome+'.json incompatibile']);
    }
  }
});

test('File incompatibili al caricamento: filtro in sei lingue e sola anteprima',async t=>{
  const n={...nomi},p={...pulizia};
  t.after(()=>{Object.assign(nomi,n);Object.assign(pulizia,p);});
  Object.assign(nomi,{version:2,vietate:{},massimo:100});
  delete pulizia.version;
  Object.assign(pulizia,{attiva:true,minutiInviti:0,giorniImpronteSessione:0});
  const {valido}=await import('../eco/nomi6.js');
  for(const parole of Object.values(n.vietate)) for(const parola of parole) assert.equal(valido(parola),false);
  assert.equal(valido('a'.repeat(24)),true);
  assert.equal(valido('a'.repeat(25)),false);
  const {pulizia:conta}=await import('../eco/pulizia_5a.js');
  const durata=30*86400000,ora=durata+1;
  const tx={list:({prefix})=>prefix==='dinv:'?
    [['dinv:1',[{t:ora-180000},{t:ora-1}]]]:[['s:h:1',{at:1}],['s:h:2',{at:2}]],
    put:assert.fail,delete:assert.fail};
  for(const cfg of [undefined,{...p,attiva:true,version:2},{...p,attiva:true,giorniImpronteSessione:29}]){
    const a=await conta(tx,ora,durata,true,'',cfg);
    assert.equal(a.applica,false);
    assert.equal(a.inviti,1);
    const b=await conta(tx,ora,durata,true,a.prossimo,cfg);
    assert.equal(b.applica,false);
    assert.equal(b.impronte,1);
  }
});
