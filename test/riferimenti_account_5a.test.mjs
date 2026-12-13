import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('eliminazione: posta, badge, classifica, amici, incarichi del Club e pareri',async()=>{
  const a=crea(), st=a.U.ctx.storage;
  const {id,token}=await a.giocatore('viola'), altro=await a.giocatore('orione');
  const club={nome:'Stelle',capo:altro.id,membri:[id,altro.id],vice:[id],
    richieste:[{id,nick:'viola'}],ingresso:{[id]:'oggi',[altro.id]:'ieri'},
    totMembri:{[id]:10,[altro.id]:20},ultimoGioco:{[id]:'oggi'}};
  const prefissi=['el:','de:','pw:2026-12-07:','pm:2026-12:','r:','badge6:'];
  for(const p of prefissi) await st.put(p+id,p==='r:'?[{messaggio:'prova'}]:10);
  await st.put({['ucl:'+id]:'Stelle','cl:stelle':club,['am:'+id]:[altro.id],['am:'+altro.id]:[id]});
  const parere=await a.chiama('/api/acc/parere',{token,corpo:{testo:'prova sintetica'}});
  assert.equal(parere.status,200);
  const r=await a.chiama('/api/acc/elimina-account',{token,corpo:{conferma:'ELIMINA'}});
  assert.equal(r.status,200);
  for(const p of [...prefissi,'am:','ucl:','u:','d:']) assert.equal(await st.get(p+id),undefined,p);
  assert.deepEqual(await st.get('am:'+altro.id),[]);
  assert.ok(await st.get('u:'+altro.id));
  const dopo=await st.get('cl:stelle');
  assert.equal(dopo.capo,altro.id);
  assert.equal(dopo.totMembri[altro.id],20);
  assert.ok(!JSON.stringify(dopo).includes(id));
  assert.equal((await a.chiama('/api/acc/io',{token})).status,401);
  // L'informativa prevede conservazione. Il test documenta il dato rimasto.
  const pareri=[...(await st.list({prefix:'par:'})).values()];
  assert.equal(pareri.length,1);
  assert.equal(pareri[0].nick,'viola');
});
