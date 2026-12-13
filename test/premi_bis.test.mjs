import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

for(const [voce,importo] of [['tutorial',20],['daily-bonus',40],['missione',20]]) {
  for(const parallele of [false,true]) for(const ripeti of [false,true]) {
    test(`${voce} · ${parallele?'parallele':'in sequenza'} · chiave ${ripeti?'identica':'diversa'}`,async()=>{
      const a=crea();
      const g=await a.giocatore('prova',{saldoServer:true});
      const st=a.U.ctx.storage;
      await st.put('cfg:eco',{scritture:true});
      const saldo=async()=> (await st.get('eco:'+g.id)).monete;
      const prima=await saldo();
      const invia=i=>a.chiama('/api/acc/movimento',{token:g.token,corpo:{voce,rif:'prova',chiave:'premio-bis-'+i}});
      const i=ripeti?1:2;
      const risposte=parallele?await Promise.all([invia(1),invia(i)]):[await invia(1),await invia(i)];
      assert.deepEqual(risposte.map(r=>r.status),[200,200]);
      assert.equal(await saldo(),prima+importo);
      assert.deepEqual(risposte.map(r=>r.j.monete??0).sort((a,b)=>a-b),[0,importo]);
    });
  }
}
