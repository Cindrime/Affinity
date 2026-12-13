import {test} from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('pagine admin su 10.000 profili, date uguali, fine e interruttore', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const {token} = await a.giocatore('capo',{admin:true});
  for (let i=1;i<10000;i++) {
    const id='finto'+i;
    await st.put('u:'+id,{id,nick:id,creato:'2026-12-01T12:00:00Z'});
    await st.put('d:'+id,{dati:{nativa:{punti:i,monete:100}}});
  }
  const leggi = (query='') => a.chiama('/api/gestione/utenti'+query,{token});
  const t=performance.now(), completo=await leggi(), t1=performance.now();
  assert.equal(completo.j.totale,10000);
  assert.equal(completo.j.utenti.length,10000);
  assert.deepEqual(Object.keys(completo.j).sort(),['totale','utenti']);
  for (const inizio of [0,9990,10000,10100]) {
    const prima=performance.now();
    const r=await leggi('?limite=50&inizio='+inizio);
    if (!inizio) console.log('Completo / pagina 50 ms',t1-t,performance.now()-prima);
    assert.deepEqual(r.j,{totale:10000,utenti:completo.j.utenti.slice(inizio,inizio+50)});
  }
  assert.equal((await leggi('?limite=201')).status,400);
  assert.equal((await leggi('?limite=10&inizio=-1')).status,400);
  await st.put('cfg:pagine-utenti:v1',{attivo:false});
  assert.deepEqual((await leggi('?limite=10')).j,completo.j);
});
