import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('esportazione privata riservata alla sessione e senza credenziali',async()=>{
  const a=crea(), st=a.U.ctx.storage, path='/api/acc/esporta-dati';
  const x=await a.giocatore('Viola'), y=await a.giocatore('Orione',{admin:true});
  await st.put('d:'+x.id,{dati:{nativa:{partite:500,posseduti:['badge_party_oro','cornice_oro'],
    storico:[{id:'p1',p:'bosco',r:true,token:'segreto',amico:y.nick}]}}});
  await st.put('badge6:'+x.id,{inviati:['badge_tornei_oro'],attesa:['badge_party_argento']});
  assert.equal((await a.chiama(path)).status,401);
  assert.equal((await a.chiama(path+'?id='+x.id,{token:y.token})).status,400);
  assert.equal((await a.chiama(path,{token:y.token,corpo:{id:x.id}})).status,405);
  const proprio=await a.chiama(path,{token:y.token});
  assert.equal(proprio.j.profilo.id,y.id);
  assert.deepEqual(proprio.j.partite.storico,[]);
  assert.deepEqual(proprio.j.badge.posseduti,[]);
  const r=await a.U.fetch(new Request('https://x'+path,{headers:{authorization:'Bearer '+x.token}}));
  assert.equal(r.status,200);
  assert.match(r.headers.get('cache-control'),/no-store/);
  const j=await r.json();
  assert.equal(j.profilo.id,x.id);
  assert.deepEqual(j.partite,{partite:500,storico:[{id:'p1',p:'bosco',r:true}]});
  assert.deepEqual(j.badge,{posseduti:['badge_party_oro'],inviati:['badge_tornei_oro']});
  assert.doesNotMatch(JSON.stringify(j),/orione|token|password|salt|hash|segreto|appleSub/i);
});
