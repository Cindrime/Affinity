import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import worker from '../eco/worker_avventure.js';

test('Attivi per giorno di Roma, CSV aggregato su 10000 profili',async()=>{
  const a=crea(), st=a.U.ctx.storage, path='/api/gestione/attivi';
  const {token}=await a.giocatore('Capo',{admin:true});
  assert.equal((await a.chiama(path)).status,403);
  const leggi=()=>a.chiama(path,{token});
  assert.equal((await leggi()).j.giorni.at(-1).attivi,0);
  for(let i=0;i<10000;i++) {
    await st.put('u:privato'+i,{creato:i%2?'2026-12-04T23:30Z':'2026-12-03T11:00Z'});
    await st.put('lgd:2026-12-05:privato'+i,3);
  }
  const righe=(await leggi()).j.giorni;
  assert.equal(righe.length,30);
  assert.deepEqual(righe.at(-1),{giorno:'2026-12-05',attivi:10000,nuovi:5000,tornati:5000});
  const r=await worker.fetch(new Request('https://affinity.test'+path+'?formato=csv',
    {headers:{authorization:'Bearer '+token}}),a.env,{waitUntil(){}});
  assert.match(r.headers.get('content-type'),/^text\/csv/);
  const csv=(await r.text()).trim().split('\r\n');
  assert.equal(csv.length,31);
  assert.equal(csv[0],'giorno,attivi,nuovi,tornati');
  assert.equal(csv.at(-1),'2026-12-05,10000,5000,5000');
  assert.ok(csv.slice(1).every(s=>/^\d{4}-\d\d-\d\d(,\d+){3}$/.test(s)));
  await st.put('cfg:attivi-csv:v1',{attivo:false});
  assert.equal((await leggi()).status,404);
});
