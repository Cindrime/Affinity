import {test} from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('ambito amici segue aggiunta e rimozione anche con classifica generale in cache',async () => {
  const app = crea();
  const io = await app.giocatore('orione');
  const amica = await app.giocatore('vega');
  const altro = await app.giocatore('sirio');
  for (const [g,punti] of [[io,1000],[amica,1100],[altro,1200]]) {
    await app.U.ctx.storage.put('el:'+g.id,punti);
  }
  const api = async (rotta,corpo) => {
    const r = await app.chiama('/api/acc/'+rotta,{token:io.token,corpo});
    assert.equal(r.status,200);
    return r.j;
  };
  const tutti = () => api('classifica',{tipo:'livello'});
  const amici = () => api('classifica',{tipo:'livello',ambito:'amici'});
  const generale = await tutti();
  assert.deepEqual(generale,await api('classifica',{tipo:'livello',ambito:'tutti'}));
  assert.deepEqual(generale.classifica.map(r=>r.nick),[altro.nick,amica.nick,io.nick]);
  const solo = await amici();
  assert.equal(solo.totale,1);
  assert.deepEqual(solo.classifica.map(r=>r.nick),[io.nick]);
  await api('amico-aggiungi',{codice:amica.nick});
  const insieme = await amici();
  assert.equal(insieme.totale,2);
  assert.deepEqual(insieme.classifica.map(r=>r.nick),[amica.nick,io.nick]);
  assert.equal(insieme.mia.pos,2);
  await api('amico-togli',{nick:amica.nick});
  assert.deepEqual(await amici(),solo);
  assert.deepEqual(await tutti(),generale);
});
