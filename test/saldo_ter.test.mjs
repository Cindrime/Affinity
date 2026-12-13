import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
for(const iniziale of [74,75,149]) test('Due spese da 75 con saldo '+iniziale,async()=>{
  const a=crea(),st=a.U.ctx.storage,g=await a.giocatore('conto',{monete:iniziale,saldoServer:true});
  await st.put('cfg:eco',{scritture:true});
  const paga=i=>a.chiama('/api/acc/movimento',{token:g.token,corpo:{voce:'spesa:aiuto-gettoni3',chiave:'acquisto-'+i,monete:75}});
  const r=await Promise.all([paga(1),paga(2)]);
  assert.deepEqual(r.map(x=>x.status).sort(),iniziale<75?[402,402]:[200,402]);
  assert.equal((await st.get('eco:'+g.id)).monete,iniziale%75);
});
