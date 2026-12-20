import test from 'node:test';
import assert from 'node:assert/strict';
import {once} from 'node:events';
import {creaAnteprima} from '../strumenti/web/anteprima.mjs';
import {INTERRUTTORI} from '../eco/interruttori.js';

test('Archivio in anteprima: lingua corretta, nessun accesso alle altre API', async t=>{
  const server=creaAnteprima().listen(0,'127.0.0.1');
  t.after(()=>server.close());
  await once(server,'listening');
  const get=path=>fetch('http://127.0.0.1:'+server.address().port+'/api/'+path);
  const calendario=await (await get('daily/archivio')).json();
  assert.ok(calendario.oggi);
  const r=await (await get('daily/ieri?lingua=de')).json();
  assert.equal(r.lingua,'de');
  assert.equal(r.disponibile,false);
  assert.ok(r.giorno<calendario.oggi);
  assert.equal((await get('daily/esito')).status,404);
  assert.equal((await get('acc/registra')).status,404);
});

test('Il pannello può controllare separatamente tutte le varianti del gioco',()=>{
  for (const nome of ['daily_ieri','bivio','testimone_bugiardo','intesa_2v2','bluff_battaglia']){
    const voci=INTERRUTTORI.filter(x=>x.chiave==='funzioni.'+nome);
    assert.equal(voci.length,1,nome);
    assert.equal(voci[0].dove,'aspetto');
    assert.equal(voci[0].predefinito,true);
  }
});
