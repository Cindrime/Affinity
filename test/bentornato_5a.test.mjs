import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {alRientro} from '../eco/bentornato.js';
import base from '../eco/bentornato.json' with {type:'json'};
test('profilo invariato se spento, soglia esatta, un solo messaggio',async()=>{
  const a=crea(), st=a.U.ctx.storage, {token,id}=await a.giocatore('Viola');
  const io=async()=> (await a.chiama('/api/acc/io',{token})).j;
  assert.equal((await io()).bentornato,undefined);
  assert.equal(await st.get('rientro:'+id),undefined);
  const salva=giorni=>a.U.fetch(new Request('https://x/api/admin/bentornato?k='+a.env.AFFINITY_TOKEN,
    {method:'POST',headers:{origin:'https://x'},body:new URLSearchParams({giorni,attivo:1})}));
  assert.equal((await salva(0)).status,400);
  assert.equal((await salva(1)).status,303);
  assert.equal((await io()).bentornato,undefined);
  a.orologio.ora+=86400000-1;
  assert.equal((await io()).bentornato,undefined);
  a.orologio.ora+=86400000;
  assert.equal((await io()).bentornato.messaggio,base.testi.it);
  assert.equal((await io()).bentornato,undefined);
  await a.chiama('/api/acc/elimina-account',{token,corpo:{conferma:'ELIMINA'}});
  assert.equal(await st.get('rientro:'+id),undefined);
});
test('sei lingue e accessi simultanei',async()=>{
  const st=crea().U.ctx.storage;
  await st.put('cfg:bentornato',{version:1,attivo:true,giorni:14});
  for(const l of ['it','en','es','fr','de','pt-BR']){
    await alRientro(st,l,l,0);
    const apri=()=>alRientro(st,l,l,14*86400000);
    const risposte=await Promise.all([apri(),apri()]);
    assert.deepEqual(risposte.filter(x=>x.bentornato).map(x=>x.bentornato.messaggio),[base.testi[l]]);
  }
});
