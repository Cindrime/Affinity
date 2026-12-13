import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('conferma, doppio clic, cancellazione dopo anteprima, badge posseduto e registro',async()=>{
  const a=crea(), st=a.U.ctx.storage, path='/api/admin/badge?k='+a.env.AFFINITY_TOKEN;
  const {id}=await a.giocatore('prima'), altro=await a.giocatore('seconda');
  for(const k of [id,altro.id]) await st.put('badge6:'+k,{partyVinte:25});
  await st.put('d:'+id,{dati:{nativa:{posseduti:['badge_party_bronzo']}}});
  const anteprima=(await a.chiama(path+'&json')).j.totali;
  assert.equal(anteprima.badge_party_argento,2);
  assert.equal(anteprima.badge_party_bronzo,1);
  await st.delete('u:'+altro.id);
  const invia=(confermo='si',origin='https://x')=>a.U.fetch(new Request('https://x'+path,{
    method:'POST',headers:{origin},body:new URLSearchParams({azione:'assegna',confermo})}));
  assert.equal((await invia('no')).status,400);
  assert.equal((await invia('si','https://y')).status,403);
  const risultati=await Promise.all([invia(),invia()].map(async r=>(await r).json()));
  assert.equal(risultati.reduce((n,r)=>n+r.assegnati,0),1);
  assert.deepEqual((await st.get('r:'+id)).map(r=>r.oggetto),['badge_party_argento']);
  assert.equal(await st.get('r:'+altro.id),undefined);
  assert.ok(await a.R.ctx.storage.get('azioniAdminN'));
  await st.delete('r:'+id);
  assert.equal((await (await invia()).json()).assegnati,0);
  await st.put('cfg:retro-badge:v1',{attivo:false});
  assert.equal((await invia()).status,403);
});
