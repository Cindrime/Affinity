import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import base from '../eco/manutenzione.json' with {type:'json'};

test('Dieci letture pubbliche, sei lingue e ripiego italiano durante la finestra UTC',async()=>{
  const a=crea(), st=a.U.ctx.storage;
  const cfg={version:1,attivo:true,inizio:'2026-12-05T10:00',fine:'2026-12-05T11:00'};
  await st.put('cfg:manutenzione',cfg);
  for (const p of ['eventi','daily','casi','categorie','difficolta','enigmi','enigmi-amati',
    'enigmi-categoria','enigmi-conta','enigmi-uno']) {
    for (const [lingua,errore] of Object.entries(base.testi)) {
      const r=await a.chiama('/api/'+p+'?lingua='+lingua);
      assert.equal(r.status,503,p);
      assert.deepEqual(r.j,{codice:'manutenzione',errore,fine:cfg.fine+'Z'});
    }
  }
  assert.equal((await a.chiama('/api/eventi?lingua=xx')).j.errore,base.testi.it);
  assert.equal((await a.chiama('/api/eventi',{intestazioni:{'accept-language':'en-US,en;q=0.8'}})).j.errore,base.testi.en);
  assert.equal((await a.chiama('/api/admin/manutenzione')).status,403);
  await st.put('cfg:manutenzione',{...cfg,risposte:false});
  assert.equal((await a.chiama('/api/eventi')).status,200);
  await st.put('cfg:manutenzione',cfg);
  a.orologio.ora+=3600000;
  assert.equal((await a.chiama('/api/eventi')).status,200);
});
