import test from 'node:test';
import assert from 'node:assert/strict';
import scritture from '../eco/limiti_scritture.json' with {type:'json'};
import recupero from '../eco/tentativi_recupero.json' with {type:'json'};

test('File incompatibili isolati, limiti salvati ancora applicati',async t=>{
  const originali=[{...scritture},{...recupero}];
  t.after(()=>{
    Object.assign(scritture,originali[0]);
    Object.assign(recupero,originali[1]);
  });
  Object.assign(scritture,{attivo:true,version:2});
  Object.assign(recupero,{attivo:true,massimo:0});
  const {perId,nelDO}=await import('../eco/interruttori.js');
  const {supera,gestisciLimiti}=await import('../eco/limiti_scritture.js');
  const {pannelloTentativi,verificaCodice}=await import('../eco/tentativi_recupero.js');
  const dati=new Map();
  const st={get:k=>dati.get(k),put:()=>assert.fail('scrittura inattesa'),transaction:fn=>fn(st)};
  for(const [id,fn] of [['limiti-scritture',gestisciLimiti],['tentativi-recupero',pannelloTentativi]]){
    assert.equal(perId.has(id),false);
    assert.equal((await nelDO(st,'utenti',{method:'POST'},{id,acceso:true})).status,400);
    assert.equal((await fn(new Request('https://x/'),st,'k')).status,403);
    for(const method of ['GET','POST'])
      assert.equal((await fn(new Request('https://x/?k=k',{method,headers:{origin:'https://x'}}),st,'k')).status,503);
  }
  dati.set('limiti5a:id:inviti',{giorno:1,n:2});
  dati.set('tentativi-recupero:id',[1000]);
  const limite=()=>supera(st,'id','inviti',1);
  const verifica=()=>verificaCodice(st,'id','esempio','valore',2000);
  assert.equal(await limite(),false);
  assert.equal(await verifica(),410);
  dati.set('cfg:limiti-scritture',{...originali[0],attivo:true,inviti:2});
  dati.set('cfg:tentativi-recupero',{...originali[1],attivo:true});
  assert.equal(await limite(),true);
  assert.equal(await verifica(),429);
});

test('Schemi v1 e limiti numerici',async()=>{
  const {validaScritture,validaRecupero}=await import('../eco/limiti_versionati_5a.js');
  for(const [d,valida,massimi] of [[scritture,validaScritture,{pareri:100,segnalazioni:100,amicizie:100,inviti:100}],
    [recupero,validaRecupero,{massimo:50,secondi:900}]]){
    assert.equal(valida(d),true);
    for(const x of [null,{}, {...d,version:'1'},{...d,version:2},{...d,attivo:1}]) assert.equal(valida(x),false);
    for(const [k,max] of Object.entries(massimi)){
      for(const v of [1,max]) assert.equal(valida({...d,[k]:v}),true);
      for(const v of [0,1.5,'1',max+1,undefined]) assert.equal(valida({...d,[k]:v}),false);
    }
  }
});
