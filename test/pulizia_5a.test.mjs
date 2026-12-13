import {test} from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {pulizia} from '../eco/pulizia_5a.js';
import base from '../eco/pulizia_5a.json' with {type:'json'};

test('Anteprima admin su più pagine, nessuna cancellazione da spento',async()=>{
  const a=crea(), st=a.U.ctx.storage, ora=a.U.adesso(), durata=30*86400000;
  const {token}=await a.giocatore('capo',{admin:true});
  for(let i=0;i<52;i++) await st.put('dinv:'+i,[{t:ora-180000},{t:ora-179999}]);
  await st.put('s:h:vecchia',{at:ora-durata});
  await st.put('s:h:recente',{at:ora-durata+1});
  const url='/api/gestione/pulizia-temporanei';
  assert.equal((await a.chiama(url)).status,403);
  for(const corpo of [undefined,{esegui:true}]) {
    const r=await a.chiama(url,{token,corpo});
    assert.deepEqual(r.j,{applica:false,inviti:52,impronte:1});
    assert.equal((await st.get('dinv:0')).length,2);
    assert.ok(await st.get('s:h:vecchia'));
  }
  const prova=(cursore,esegui,cfg={...base,attiva:true})=>st.transaction(tx=>pulizia(tx,ora,durata,esegui,cursore,cfg));
  assert.equal((await prova('',true,{...base,attiva:true,minutiInviti:1})).applica,false);
  assert.equal((await prova('',false)).applica,false);
  assert.equal((await st.get('dinv:0')).length,2);
  let prossimo='';
  do { prossimo=(await prova(prossimo,true)).prossimo; } while(prossimo);
  assert.deepEqual(await st.get('dinv:0'),[{t:ora-179999}]);
  assert.equal(await st.get('s:h:vecchia'),undefined);
  assert.ok(await st.get('s:h:recente'));
  assert.deepEqual((await a.chiama(url,{token})).j,{applica:false,inviti:0,impronte:0});
});
