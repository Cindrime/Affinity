import test from 'node:test';
import assert from 'node:assert/strict';
import {crea,storage} from './ambiente.mjs';
import {ripristinaEventi} from '../eco/ripristino_eventi_5a.js';
import base from '../eco/eventi_5a.json' with {type:'json'};

const key='eventi:v1';
const bozza={...base.eventi[0], id:'privato',attivo:true, note:'non stampare'};
const salvato={...base,attivo:true,eventi:[bozza]};

test('Il ripristino conserva le bozze dei due formati e non crea calendari assenti',async()=>{
  const st=storage();
  assert.equal(await ripristinaEventi(st,key,base),true);
  assert.equal(await st.get(key),undefined);
  for (const c of [salvato,{...salvato,version:1}]) {
    await st.put(key,c);
    for (let i=0;i<2;i++) {
      assert.equal(await ripristinaEventi(st,key,{...base,version:1}),true);
      assert.deepEqual(await st.get(key),{...c,attivo:base.attivo,eventi:[{...bozza,attivo:false}]});
    }
  }
});

test('Versioni discordanti, future e campi non leggibili lasciano il dato intatto',async()=>{
  const st=storage();
  for(const errore of [null,{}, {...salvato,version:2},{...salvato,versione:2},
    {...salvato,version:'1'},{...salvato,attivo:1},{...salvato,eventi:{}},
    {...salvato,eventi:[bozza,null]},{...salvato,eventi:[{id:'privato'}]}]) {
    for (const [iniziale,c] of [[errore,salvato],[base,errore]]) {
      await st.put(key,c);
      const log=[];
      assert.equal(await ripristinaEventi(st,key,iniziale,x=>log.push(x)),false);
      assert.deepEqual(await st.get(key),c);
      assert.equal(log.length,1);
      assert.doesNotMatch(log[0],/privato|non stampare/);
    }
  }
});

test('La rotta admin rifiuta una versione futura prima di invalidare la cache',async()=>{
  const a=crea(),st=a.U.ctx.storage;
  const futuro={...salvato,versione:2};
  await st.put(key,futuro);
  let chiamate=0;
  a.env.RACCOLTA.get=()=>({fetch:async()=>{ chiamate++; return new Response(); }});
  const r=await a.U.fetch(new Request('https://x/api/admin/ripristino-regole?k='+a.env.AFFINITY_TOKEN,{
    method:'POST',headers:{origin:'https://x'},body:new URLSearchParams({sezione:'eventi'})}));
  assert.equal(r.status,503);
  assert.deepEqual(await st.get(key),futuro);
  assert.equal(chiamate,0);
});
