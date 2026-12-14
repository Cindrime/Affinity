// Bug 14/12/2026 (build 692): lettere della Posta cancellate tornavano come NUOVA con l'ora del momento.
// L'elenco delle cancellate ora sta sull'account: torna al telefono con «io» e «regali» e blocca i regali in attesa.
import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Posta: le lettere cancellate restano cancellate sull\'account', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const {token, id} = await a.giocatore('postapulita');
  const io = async () => (await a.chiama('/api/acc/io', {token})).j;
  const regali = async () => (await a.chiama('/api/acc/regali', {token})).j;

  // alla prima apertura arriva il benvenuto (una volta sola)
  await io();
  let r = await regali();
  assert.ok(r.regali.some(x => x.id === 'benvenuto-v1'));
  assert.deepEqual(r.cancellate, []);

  // il telefono cancella la lettera (anche prima di aver confermato il regalo): il server la toglie dall'attesa
  const c = (await a.chiama('/api/acc/posta-cancellate', {token, corpo: {ids: ['regalo-benvenuto-v1', 'settimana-2026-12-14', 'x y<>', 5]}})).j;
  assert.deepEqual(c.ids, ['regalo-benvenuto-v1', 'settimana-2026-12-14']);
  r = await regali();
  assert.equal(r.regali.some(x => x.id === 'benvenuto-v1'), false);
  assert.deepEqual(r.cancellate, ['regalo-benvenuto-v1', 'settimana-2026-12-14']);

  // un telefono «nuovo» (memoria vuota) riceve l'elenco con io e regali
  assert.deepEqual((await io()).postaCancellate, ['regalo-benvenuto-v1', 'settimana-2026-12-14']);
  assert.deepEqual((await a.chiama('/api/acc/posta-cancellate', {token})).j.ids, ['regalo-benvenuto-v1', 'settimana-2026-12-14']);

  // anche se lo stesso regalo rientrasse nella posta del server, non riparte
  await st.put('r:' + id, [{id: 'benvenuto-v1', messaggio: 'x', monete: 0}, {id: 'altro', messaggio: 'y', monete: 0}]);
  r = await regali();
  assert.deepEqual(r.regali.map(x => x.id), ['altro']);

  // niente doppioni, tetto di 1000
  await a.chiama('/api/acc/posta-cancellate', {token, corpo: {ids: ['regalo-benvenuto-v1']}});
  for (let i = 0; i < 6; i++)
    await a.chiama('/api/acc/posta-cancellate', {token, corpo: {ids: Array.from({length: 200}, (_, k) => `daily-${i}-${k}`)}});
  const tutte = (await a.chiama('/api/acc/posta-cancellate', {token})).j.ids;
  assert.equal(tutte.length, 1000);
  assert.equal(new Set(tutte).size, 1000);
  assert.equal(tutte.at(-1), 'daily-5-199');
});
