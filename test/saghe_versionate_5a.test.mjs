import test from 'node:test';
import assert from 'node:assert/strict';
import corvo from '../eco/saghe/eredita-del-corvo.json' with {type:'json'};
import misteri from '../eco/saghe/misteri-dicembre.json' with {type:'json'};
import {leggiSaga} from '../eco/saghe_versionate_5a.js';
import {versioniDati} from '../eco/salute_dati.js';

test('Formato delle saghe distinto dalla revisione degli episodi',async()=>{
  for(const d of [corvo,misteri]){
    assert.equal(leggiSaga(d.id,d,assert.fail),d);
    const [e,...resto]=d.episodi;
    const modifica=x=>({...d,episodi:[{...e,...x},...resto]});
    const aggiornata=modifica({versione:e.versione+1});
    assert.equal(leggiSaga(d.id,aggiornata,assert.fail),aggiornata);
    for(const x of [null,{},...['1',2,undefined].map(version=>({...d,version})),
      {...d,id:'altro'},{...d,raccolta:!d.raccolta},{...d,titolo:{...d.titolo,pt:' '}},
      {...d,episodi:resto},modifica({episodio:2}),modifica({versione:0}),modifica({versione:'1'}),
      ...[null,{...e.lingue.fr,capitoli:[]},{...e.lingue.fr,titolo:''}].map(fr=>modifica({lingue:{...e.lingue,fr}}))]){
      const log=[];
      assert.equal(leggiSaga(d.id,x,m=>log.push(m)),null);
      assert.deepEqual(log,[d.id+'.json incompatibile']);
    }
  }
  const v=await versioniDati();
  for(const k of ['corvo','misteri']) assert.match(v[k],/^[a-f0-9]{16}$/);
});

test('Una saga incompatibile non entra nella coda e non blocca l’altra',async t=>{
  const versione=corvo.version;
  t.after(()=>{corvo.version=versione;});
  delete corvo.version;
  const {SAGHE}=await import('../eco/saghe.js');
  assert.deepEqual(SAGHE,[misteri]);
});
