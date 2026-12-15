import test from 'node:test';
import assert from 'node:assert/strict';
import indice from '../apps/gioco/assets/dati/versioni_cataloghi.json' with {type:'json'};
import traduzioni from '../apps/gioco/assets/dati/enigmi_lingue.json' with {type:'json'};
import relazioni from '../apps/gioco/assets/dati/relazioni.json' with {type:'json'};
import {leggiTraduzioni,leggiRelazioni} from '../eco/dati_enigmi_5a.js';

const italiani=Object.keys(traduzioni).filter(id=>traduzioni[id].portata==='it').sort();

test('Cataloghi v1 senza modifiche e portata italiana conservata senza indice',()=>{
  assert.deepEqual({...leggiTraduzioni(traduzioni,indice,assert.fail)},traduzioni);
  assert.equal(leggiRelazioni(relazioni,undefined,assert.fail),relazioni);
  for(const version of [undefined,2,'1']){
    for(const registro of [{...indice,version},{version:1,file:{'enigmi_lingue.json':{version}}}]){
      const log=[];
      const r=leggiTraduzioni(traduzioni,registro,m=>log.push(m));
      assert.deepEqual(Object.keys(r).sort(),italiani);
      for(const id of italiani) assert.deepEqual(r[id],{portata:'it'});
      assert.deepEqual(log,['enigmi_lingue.json incompatibile']);
    }
    assert.deepEqual(leggiRelazioni(relazioni,{version:1,file:{'relazioni.json':{version}}},()=>{}),{});
  }
});

test('Una traduzione rotta non cambia le altre né sostituisce le risposte italiane',()=>{
  const [id,altro]=Object.keys(traduzioni).filter(k=>traduzioni[k].portata==='internazionale');
  const r=traduzioni[id];
  for(const difetto of [null,{...r,parola:'altra'},{...r,portata:'errata'},
    ...[null,{...r.lingue.en,accettate:[]},{...r.lingue.en,indizi:[' ']},{...r.lingue.en,spiegazioni:42}]
      .map(en=>({...r,lingue:{...r.lingue,en}}))]){
    const log=[];
    const esito=leggiTraduzioni({...traduzioni,[id]:difetto},indice,m=>log.push(m));
    assert.deepEqual(esito[id],{portata:'it'});
    assert.equal(esito[altro],traduzioni[altro]);
    assert.equal(log.length,1);
  }
});

test('Relazioni incompatibili: nessun termine aggiuntivo per i rivali',()=>{
  for(const d of [null,[],{}, {a:null},{a:{x:-1}},{a:{x:101}},{a:{x:'50'}}]){
    const log=[];
    assert.deepEqual(leggiRelazioni(d,undefined,m=>log.push(m)),{});
    assert.deepEqual(log,['relazioni.json incompatibile']);
  }
});

test('Server senza versione del catalogo: stessi enigmi esclusi dal gioco internazionale',async t=>{
  const voce=indice.file['enigmi_lingue.json'];
  t.after(()=>{indice.file['enigmi_lingue.json']=voce;});
  delete indice.file['enigmi_lingue.json'];
  const {enigmi,internazionale,inLingua}=await import('../eco/percorsi.js');
  assert.deepEqual([...enigmi.keys()].filter(id=>!internazionale(id)).sort(),italiani);
  for(const e of enigmi.values()) assert.equal(inLingua(e,'en'),e);
});
