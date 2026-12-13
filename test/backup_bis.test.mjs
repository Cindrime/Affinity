import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Esportazione con campo del profilo di tipo errato',async()=>{
  const a=crea(),st=a.U.ctx.storage;
  const g=await a.giocatore('nuvola'),h=await a.giocatore('raggio');
  const k='u:'+g.id;
  const sano=await st.get('u:'+h.id);
  await st.put(k,{...await st.get(k),nome:{rotto:true}});
  const profilo=await a.chiama('/api/acc/profilo',{token:h.token,corpo:{}});
  assert.equal(profilo.status,200);
  const r=await a.chiama('/api/acc/admin-backup-pagina',{intestazioni:{'x-admin':a.env.AFFINITY_TOKEN},corpo:{prefisso:'u:'}});
  assert.equal(r.status,200);
  const v=new Map(r.j.voci);
  assert.deepEqual(v.get(k).nome,{rotto:true});
  assert.equal(v.get('u:'+h.id).nick,sano.nick);
  assert.equal(r.j.finito,true);
});
