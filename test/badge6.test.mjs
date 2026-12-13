import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {conta,piazzamento} from '../eco/badge_6a.js';

const url='/api/admin/badge?k=segreto-di-prova&json';
test('spento, zero, anteprima senza modifiche e nessuna assegnazione pregressa',async()=>{
  const a=crea(), {id,token}=await a.giocatore('luce'), st=a.U.ctx.storage;
  assert.equal((await a.chiama('/api/admin/badge')).status,403);
  assert.equal((await a.chiama(url)).j.totali.badge_party_bronzo,0);
  await conta(st,id,'p',{partyVinte:5});
  const prima=structuredClone(st.mem);
  assert.equal((await a.chiama(url)).j.totali.badge_party_bronzo,1);
  assert.deepEqual(st.mem,prima);
  await st.put('config:badge6',{version:1,attivo:true});
  await a.chiama('/api/acc/io',{token});
  // Il saluto di benvenuto in posta (#436) non è un badge.
  assert.equal((await st.get('r:'+id)||[]).filter(r=>r.id!=='benvenuto-v1').length,0);
});
test('soglia esatta, duplicato, anniversario e podio',async()=>{
  const a=crea(), {id}=await a.giocatore('luna'), st=a.U.ctx.storage;
  await st.put('config:badge6',{version:1,attivo:true});
  await conta(st,id,'a',{partyVinte:4});
  assert.equal((await st.get('r:'+id)||[]).length,0);
  for(const k of ['b','b','c']) await conta(st,id,k,{partyVinte:1});
  assert.equal((await st.get('badge6:'+id)).partyVinte,6);
  assert.deepEqual((await st.get('r:'+id)).map(r=>r.oggetto),['badge_party_bronzo']);
  await conta(st,id,'gara',{tornei:1,...piazzamento(1)},Date.now()+367*86400000);
  assert.equal((await st.get('badge6:'+id)).anniversario,1);
  assert.deepEqual(piazzamento(3),{podi:true,torneiVinti:false});
  assert.equal(piazzamento(4).podi,false);
});
test('salvataggio e amicizia ripetuti',async()=>{
  const a=crea(), {id,token}=await a.giocatore('sole'), st=a.U.ctx.storage;
  await a.giocatore('stella');
  await st.put('cfg:esito-detective:v1',{attivo:false}); // compatibilità dei vecchi salvataggi
  for(let i=0;i<2;i++) {
    await a.chiama('/api/acc/amico-aggiungi',{token,corpo:{codice:'stella'}});
    await a.chiama('/api/acc/salva',{token,corpo:{dati:{nativa:{record:7,casiDetective:[{id:'caso-1',risolto:true},{id:'caso-2',risolto:false}]}}}});
  }
  const c=await st.get('badge6:'+id);
  assert.deepEqual([c.amici,c.serie,c.chiusi,c.risolti,c.primoAccesso],[1,7,2,1,1]);
});
test('pannello, protezione origine e consegna al primo posto libero',async()=>{
  const a=crea(), {id}=await a.giocatore('vega'), st=a.U.ctx.storage;
  const post=origin=>a.U.fetch(new Request('https://affinity.test'+url,{method:'POST',headers:{origin},body:new URLSearchParams({attivo:'1'})}));
  assert.equal((await post('https://altro.test')).status,403);
  assert.equal((await post('https://affinity.test')).status,303);
  await st.put('r:'+id,Array.from({length:50},()=>({oggetto:'a'})));
  await conta(st,id,'gara',{tornei:1});
  assert.equal((await st.get('r:'+id)).length,50);
  await st.put('r:'+id,[]);
  await conta(st,id);
  assert.equal((await st.get('r:'+id))[0].oggetto,'badge_tornei_bronzo');
});
