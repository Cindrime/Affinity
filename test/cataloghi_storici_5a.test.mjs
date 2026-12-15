import test from 'node:test';
import assert from 'node:assert/strict';
import indice from '../eco/formati_contenuti_5a.json' with {type:'json'};
import revisione from '../eco/revisione_catalogo.json' with {type:'json'};
import lessico from '../eco/lessico_rivali.json' with {type:'json'};
import {leggiRevisione,leggiLessico} from '../eco/cataloghi_storici_5a.js';

test('Indice e versioni dei singoli cataloghi, avvisi senza contenuto',()=>{
  for(const [nome,leggi,d,ripiego] of [['lessico_rivali.json',leggiLessico,lessico,{}],
    ['revisione_catalogo.json',leggiRevisione,revisione,null]]){
    assert.equal(leggi(d,indice,assert.fail),d);
    for(const version of [undefined,'1',2]){
      for(const registro of [{...indice,version},{version:1,file:{[nome]:{version}}}]){
        const log=[];
        assert.deepEqual(leggi(d,registro,m=>log.push(m)),ripiego);
        assert.deepEqual(log,[nome+' incompatibile']);
      }
    }
  }
});

test('Lessico inutilizzabile e revisione incompleta o incoerente',()=>{
  for(const d of [null,[],{}, {ciao:4},{ciao:' '},{'':'ciao'}])
    assert.deepEqual(leggiLessico(d,indice,()=>{}),{});
  const [prima,...resto]=revisione;
  for(const d of [null,{},resto,...[null,...[{id:resto[0].id},{id:'aehtra-0'},{originali:[]},
    {destinazione:'altro'},{motivo:''},{forme:[null]},{indizi:['x']}].map(v=>({...prima,...v}))]
    .map(r=>[r,...resto])])
    assert.equal(leggiRevisione(d,indice,()=>{}),null);
});

test('Revisione incompatibile: nessuna scrittura, marcatore già presente rispettato',async t=>{
  const nome='revisione_catalogo.json';
  const voce=indice.file[nome];
  t.after(()=>{indice.file[nome]=voce;});
  delete indice.file[nome];
  const {applicaRevisione}=await import('../eco/percorsi.js');
  const prova=gia=>applicaRevisione({transaction:fn=>fn({
    get:k=>{assert.equal(k,'editoriale:catalogo-2026-12');return gia;},
    put:assert.fail,delete:assert.fail
  })},'test',0);
  assert.equal((await prova(null)).status,503);
  assert.deepEqual(await prova({ok:true}),{ok:true,gia:true});
});
