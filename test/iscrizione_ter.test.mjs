import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {orariQualificazioni} from '../eco/qualificazioni.js';
for(const parallele of [false,true]) test('Doppia iscrizione, parallele='+parallele,async()=>{
  const a=crea(),st=a.U.ctx.storage;
  a.orologio.ora=Date.parse('2026-12-07T10:00Z');
  const g=await a.giocatore('iscritto',{monete:500});
  await st.put('cfg:eco',{scritture:true});
  await a.riservaTornei(30);
  const [{fascia}]=orariQualificazioni(a.orologio.ora);
  const entra=()=>a.chiama('/api/acc/qualificazione-iscriviti',{token:g.token,corpo:{fascia,quota:100}});
  const [x,y]=parallele?await Promise.all([entra(),entra()]):[await entra(),await entra()];
  assert.deepEqual([x.status,y.status],[200,200]);
  assert.equal(x.j.id,y.j.id);
  const tornei=await st.list({prefix:'tr:'});
  assert.deepEqual([...tornei.values()].flatMap(t=>t.iscritti.map(u=>u.id)),[g.id]);
  assert.equal((await st.get('eco:'+g.id)).monete,400);
});
