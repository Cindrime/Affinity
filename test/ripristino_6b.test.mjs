import test from 'node:test';
import assert from 'node:assert/strict';
import {Archivio} from '../worker.js';
import {crea,storage} from './ambiente.mjs';

test('Archivio · ripristino in due archivi locali vuoti',async()=>{
  const originale=crea();
  const g=await originale.giocatore('esempio',{monete:42});
  await originale.enigmi(3);
  const copie=storage();
  const azione=async (a,operazione)=>{
    const archivio=new Archivio({storage:copie},a.env);
    const r=await archivio.fetch(new Request('https://example.org/'+operazione,{
      method:'POST',body:JSON.stringify({data:'2026-12-01'})}));
    assert.equal(r.status,200);
    return r.json();
  };
  const b=await azione(originale,'backup');
  assert.ok(b.ok);
  const vuoto=crea();
  assert.equal(vuoto.U.ctx.storage.mem.size+vuoto.R.ctx.storage.mem.size,0);
  const r=await azione(vuoto,'ripristina');
  assert.equal(r.ripristinate,b.backup.chiavi.utenti+b.backup.chiavi.raccolta);
  const get=(a,t,k)=>a[t].ctx.storage.get(k);
  for(const [t,k] of [['U','u:'+g.id],['U','d:'+g.id],['R','qN'],['R','q:000000001'],['R','q:000000003']]){
    const atteso=await get(originale,t,k);
    assert.ok(atteso);
    assert.deepEqual(await get(vuoto,t,k),atteso);
  }
});
