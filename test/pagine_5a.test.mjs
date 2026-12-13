import {test} from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Classifica, posta e storico personale con inizio a zero',async()=>{
  const a=crea(), st=a.U.ctx.storage,{id,token}=await a.giocatore('luna');
  const lista=Array.from({length:5},(_,i)=>({id:String(i)}));
  await st.put('r:'+id,lista);
  await st.put('d:'+id,{dati:{nativa:{storico:lista}}});
  for(let i=0;i<5;i++){
    await st.put('u:'+i,{nick:'test'+i});
    await st.put('el:'+i,2000-i);
  }
  await st.put('el:assente',1999.5);
  for(const via of ['classifica','regali','storico']){
    const leggi=async q=>(await a.chiama('/api/acc/'+via+q,{token})).j[via];
    const tutte=await leggi('');
    assert.equal(tutte.length,5);
    for(const i of [0,2,4,5,10]) assert.deepEqual(await leggi('?limite=2&inizio='+i),tutte.slice(i,i+2));
    assert.deepEqual((await a.chiama('/api/acc/'+via,{token,corpo:{inizio:2,limite:2}})).j[via],tutte.slice(2,4));
    assert.equal((await a.chiama('/api/acc/'+via+'?inizio=-1',{token})).status,400);
  }
  assert.equal((await a.chiama('/api/acc/storico')).status,401);
});
