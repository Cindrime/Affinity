import test from 'node:test';
import assert from 'node:assert/strict';
import {Archivio} from '../worker.js';
import {crea, storage} from './ambiente.mjs';

test('Ripristino su copia vuota · ogni account conserva le proprie cancellazioni', async () => {
  const origine = crea();
  const primo = await origine.giocatore('primaposta');
  const secondo = await origine.giocatore('secondaposta');
  const regalo = 'benvenuto-v1';
  const settimana = 'settimana-2026-12-14';
  const casi = [
    [primo, ['regalo-' + regalo], false],
    [secondo, [settimana], true],
  ];
  for (const [{token}, ids] of casi) {
    await origine.chiama('/api/acc/io', {token});
    const prima = await origine.chiama('/api/acc/regali', {token});
    assert.ok(prima.j.regali.some(x => x.id === regalo));
    const esito = await origine.chiama('/api/acc/posta-cancellate', {token, corpo: {ids}});
    assert.deepEqual(esito.j.ids, ids);
  }

  const copie = storage();
  async function esegui(ambiente, azione) {
    const archivio = new Archivio({storage: copie}, ambiente.env);
    const risposta = await archivio.fetch(new Request('https://example.org/' + azione, {
      method: 'POST', body: JSON.stringify({data: '2026-12-14'}),
    }));
    assert.equal(risposta.status, 200);
    return risposta.json();
  }
  const copia = await esegui(origine, 'backup');
  assert.ok(copia.ok);
  const nuova = crea();
  assert.equal(nuova.U.ctx.storage.mem.size + nuova.R.ctx.storage.mem.size, 0);
  const ripristino = await esegui(nuova, 'ripristina');
  assert.equal(ripristino.ripristinate, copia.backup.chiavi.utenti + copia.backup.chiavi.raccolta);

  for (const [{token}, ids, visibile] of casi) {
    const profilo = await nuova.chiama('/api/acc/io', {token});
    assert.equal(profilo.status, 200);
    assert.deepEqual(profilo.j.postaCancellate, ids);
    const posta = await nuova.chiama('/api/acc/regali', {token});
    assert.equal(posta.status, 200);
    assert.deepEqual(posta.j.cancellate, ids);
    assert.equal(posta.j.regali.some(x => x.id === regalo), visibile);
  }
});
