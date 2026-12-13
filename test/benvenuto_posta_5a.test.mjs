import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {benvenuto} from '../eco/benvenuto_posta_5a.js';
import base from '../eco/benvenuto_posta_5a.json' with {type:'json'};

test('Prima apertura in sei lingue, simultanea e dopo conferma',async()=>{
  const a=crea(), st=a.U.ctx.storage;
  for(const lingua of ['it','en','es','fr','de','pt','xx']){
    const {token,id}=await a.giocatore('test'+lingua);
    await st.put('u:'+id,{...await st.get('u:'+id),lingua});
    const apri=async()=> (await a.chiama('/api/acc/regali',{token})).j.regali;
    const avvio=()=>a.chiama('/api/acc/io',{token});
    await Promise.all([avvio(),avvio()]);
    const posta=await apri();
    assert.equal(posta.length,1);
    assert.equal(posta[0].messaggio,base.benvenuto[lingua==='pt'?'pt-BR':lingua]??base.benvenuto.it);
    assert.equal(posta[0].monete,0);
    await a.chiama('/api/acc/regali-ok',{token,corpo:{ids:['benvenuto-v1']}});
    await avvio();
    assert.deepEqual(await apri(),[]);
    await st.delete('u:'+id);
    await st.delete('badge6:'+id);
    await benvenuto(st,id,Date.now());
    assert.equal(await st.get('r:'+id),undefined);
  }
});
