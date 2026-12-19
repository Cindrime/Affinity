import test from 'node:test';
import assert from 'node:assert/strict';
import {once} from 'node:events';
import {creaAnteprima} from '../strumenti/web/anteprima.mjs';
import {crea} from './ambiente.mjs';
import {percorsi} from '../eco/percorsi.js';

test('anteprima privata: il primo tentativo del rivale non interrompe la sincronizzazione', async t => {
  const gioco = crea(), st = gioco.U.ctx.storage;
  const server = creaAnteprima(gioco).listen(0, '127.0.0.1');
  t.after(() => server.close());
  await once(server, 'listening');
  const base = 'http://127.0.0.1:' + server.address().port + '/api/acc/';
  let token;
  async function api(rotta, dati) {
    const r = await fetch(base + rotta, {
      method:'POST', headers:token ? {authorization:'Bearer ' + token} : {},
      body:JSON.stringify({lingua:'it', ...dati}),
    });
    const j = await r.json();
    assert.equal(r.status, 200, j.errore);
    return j;
  }
  token = (await api('ospite')).token;
  const {codice} = (await api('duello-classica-cerca', {enigma:percorsi.classica[0]})).duello;
  const key = 'dl:' + codice;
  const d = await st.get(key);
  d.t -= 7000;
  await st.put(key, d);
  assert.ok((await api('duello-stato', {codice})).duello.avversario);
  const gara = await st.get(key);
  gara.passiRivale = [{secondi:1, parola:'matite', indizi:1, esatta:false}];
  gara.via -= 2000;
  await st.put(key, gara);
  await api('duello-mossa', {codice, best:2.36, tentativi:1, risolta:false});
  assert.equal((await api('duello-stato', {codice})).duello.io.best, 2.36);
  assert.equal((await st.get(key)).b.tent, 1);
  const rotta = await fetch(base + 'duello-mossa', {method:'POST', body:'{'});
  assert.equal(rotta.status, 400);
  assert.ok((await rotta.json()).errore);
});
