import test from 'node:test';
import assert from 'node:assert/strict';
import file from '../eco/stati_fasce.json' with {type:'json'};
import {leggiTestiFasce} from '../eco/testi_fasce_5a.js';

test('Sei terne di testi con un solo segnaposto nel conto alla rovescia',()=>{
  assert.equal(leggiTestiFasce(file,assert.fail),file);
  const rifiuta=d=>{
    const log=[];
    assert.equal(leggiTestiFasce(d,m=>log.push(m)),null);
    assert.deepEqual(log,['stati_fasce.json incompatibile']);
  };
  for(const d of [null,{},...['1',2,undefined].map(version=>({...file,version})),
    {...file,messaggi:1},{...file,testi:null},{...file,testi:{...file.testi,extra:[]}}]) rifiuta(d);
  for(const [l,[a,c,t]] of Object.entries(file.testi)){
    const testi={...file.testi};
    delete testi[l];
    rifiuta({...file,testi});
    for(const v of [null,[a,c],[a,c,t,t],[' ',c,t],[a,null,t],[a,c,42],[a,c,'min'],
      [a,c,'{n} {n}'],[a,c,'{n} {altro}'],[a,c,'{{n}}'],[a+'{n}',c,t],[a,c+'{n}',t]])
      rifiuta({...file,testi:{...testi,[l]:v}});
  }
});

test('Catalogo senza versione: qualificazioni intatte anche con messaggi attivi',async t=>{
  const originale=file.version;
  t.after(()=>{file.version=originale;});
  delete file.version;
  const log=[];
  const warn=t.mock.method(console,'warn',m=>log.push(m));
  const {statoFascia,messaggiFasce}=await import('../eco/stati_fasce.js');
  warn.mock.restore();
  assert.deepEqual(log,['stati_fasce.json incompatibile']);
  const st={get:async()=>({versione:1,messaggi:true})};
  const ora=Date.parse('2026-12-07T12:00Z');
  assert.equal(statoFascia(null,ora,'it'),undefined);
  for(const fasce of [[],[{inizio:'2026-12-07T12:30Z'}]]){
    const q={fasce,scelta:'a'};
    const prima=structuredClone(q);
    await messaggiFasce(st,q,ora,'pt-BR');
    assert.deepEqual(q,prima);
  }
});
