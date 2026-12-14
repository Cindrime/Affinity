import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {enigmi} from '../eco/percorsi.js';
import worker from '../eco/worker_avventure.js';
import {pulizia} from '../eco/pulizia_5a.js';
import base from '../eco/pulizia_5a.json' with {type:'json'};

const giorno = 86400000;

test('il link pubblico non crea una partita datata da cancellare', async () => {
  const a = crea();
  const utenti = a.U.ctx.storage;
  await utenti.put('config:sfida-diretta', {version:1, attivo:true});
  const prima = await utenti.list({});
  const id = enigmi.keys().next().value;
  const link = '/e/' + id + '?formato=json&avvio=1&ospite=1';
  for (const parametri of ['', '&giocato=1', '&scade=1600000000000']) {
    const r = await a.chiama(link + parametri);
    assert.equal(r.status, 200);
    assert.equal(r.j.saltaIntroduzione, parametri === '');
  }
  // L'imbuto conta visite per giorno, senza indicare chi abbia giocato.
  const attese = [];
  const pagina = await worker.fetch(new Request('https://affinity.test/e/' + id),
    a.env, {waitUntil: p => attese.push(p)});
  assert.equal(pagina.status, 200);
  await Promise.all(attese);
  const visite = await a.R.ctx.storage.list({prefix:'imbl:'});
  assert.deepEqual([...visite.values()], [{visite:1}]);
  assert.deepEqual(await utenti.list({}), prima);
});

test('dopo tre giorni la pulizia rimuove l’invito scaduto, non lo storico della sfida fra amici', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const x = await a.giocatore('luna'), y = await a.giocatore('sole');
  const api = (g, via, corpo) => a.chiama('/api/acc/' + via, {token:g.token, corpo});
  await api(x, 'amico-aggiungi', {codice:y.nick});
  const {id} = (await api(x, 'sfida-crea', {nick:y.nick, enigma:'prova'})).j.sfida;
  for (const g of [x,y]) {
    const r = await api(g, 'sfida-esito', {id, risolta:true, secondi:10, indizi:2, tentativi:3});
    assert.equal(r.status, 200);
  }
  const protette = ['sf:'+id, 'sfl:'+x.id, 'sfl:'+y.id, 'd:'+x.id, 'd:'+y.id];
  const prima = await st.get(protette);
  assert.equal(prima.size, protette.length);
  const ora = a.U.adesso() + 3 * giorno;
  const chiave = 'dinv:' + y.id;
  await st.put(chiave, [{t:a.U.adesso()}, {t:ora-1000}]);
  for (const esegui of [false, true]) {
    let cursore = '', inviti = 0;
    do {
      const pagina = await st.transaction(tx =>
        pulizia(tx, ora, 30 * giorno, esegui, cursore, {...base, attiva:true}));
      inviti += pagina.inviti;
      cursore = pagina.prossimo;
    } while (cursore);
    assert.equal(inviti, 1);
    assert.equal((await st.get(chiave)).length, esegui ? 1 : 2);
    assert.deepEqual(await st.get(protette), prima);
  }
});
