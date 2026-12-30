import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {percorsi, enigmi} from '../eco/percorsi.js';

async function banco(t, scritture = true, cache = true) {
  const a = crea(), st = a.U.ctx.storage;
  t.mock.timers.enable({apis: ['Date'], now: a.orologio.ora});
  const trascorri = ms => t.mock.timers.setTime(a.orologio.ora += ms);
  await st.put('cfg:eco', {scritture});
  await st.put('cache5a:classifica', {version: 1, attivo: cache, secondi: 15});
  const creaUtente = nick => a.giocatore(nick, {saldoServer: scritture, duello: 1000});
  const x = await creaUtente('sirio'), y = await creaUtente('antares');
  async function api(g, via, corpo) {
    const {status, j} = await a.chiama('/api/acc/' + via, {token: g.token, corpo});
    assert.equal(status, 200, j?.errore);
    return j;
  }
  const classifica = g => api(g, 'classifica', {tipo: 'duelli'});
  const stato = async (g, codice) => (await api(g, 'duello-stato', {codice})).duello;
  async function abbina(classica = false) {
    const cerca = g => api(g, classica ? 'duello-classica-cerca' : 'duello-cerca',
      {enigma: (classica ? percorsi.classica : percorsi.classificata)[0]});
    const primo = await cerca(x), secondo = await cerca(y);
    assert.equal(primo.duello.codice, secondo.duello.codice);
    return secondo.duello;
  }
  return {x, y, api, st, trascorri, classifica, stato, abbina};
}

for (const cache of [true, false]) {
  for (const scritture of [true, false]) {
    test(`Il risultato è subito in classifica, cache pubblica ${cache}, economia ${scritture}`, async t => {
      const {x, y, api, classifica, abbina} = await banco(t, scritture, cache);
      const {codice, enigma, enigmaDati} = await abbina();
      const iniziale = await classifica(x);
      assert.equal(iniziale.mia.valore, 1000);
      const mossa = {codice, risolta: true, tentativi: 1, parola: enigmaDati?.parola ?? enigmi.get(enigma).parola};
      const {duello} = await api(x, 'duello-mossa', mossa);
      assert.equal(duello.io.ratingDopo, 1016);
      const lista = await classifica(y);
      assert.deepEqual(lista.classifica.map(r => [r.nick, r.valore]), [[x.nick, 1016], [y.nick, 984]]);
      assert.deepEqual(lista.mia, {pos: 2, valore: 984});
      await api(x, 'duello-mossa', mossa);
      assert.deepEqual((await classifica(x)).mia, {pos: 1, valore: 1016});
    });
  }
}

for (const primo of [true, false]) {
  test(`Assenza dal primo istante del ${primo ? 'primo' : 'secondo'} abbinato, un solo esito`, async t => {
    const {x, y, classifica, stato, abbina, trascorri, st} = await banco(t);
    const presente = primo ? y : x, assente = primo ? x : y;
    const {codice} = await abbina();
    trascorri(45000);
    assert.equal((await stato(presente, codice)).vincitore, '');
    assert.equal((await classifica(presente)).mia.valore, 1000);
    trascorri(1);
    const fine = await stato(presente, codice);
    assert.equal(fine.vincitore, presente.nick);
    assert.equal(fine.motivo, 'abbandono');
    assert.equal((await classifica(presente)).mia.valore, 1016);
    assert.equal((await stato(assente, codice)).io.ratingDopo, 984);
    for (const g of [presente, assente]) assert.equal((await st.get('eco:' + g.id)).duelliClass, 1);
  });
}

test('La rivincita attende 45 secondi dalla partenza effettiva, senza cambiare il rating', async t => {
  const {x, y, api, stato, classifica, abbina, trascorri} = await banco(t);
  const prima = await abbina();
  await api(x, 'duello-mossa', {codice: prima.codice, arreso: true});
  const {duello: {codice}} = await api(x, 'duello-rivincita', {codice: prima.codice, enigma: percorsi.classica[0]});
  trascorri(70000);
  assert.equal((await api(y, 'duello-entra', {codice})).duello.iniziato, true);
  assert.equal((await stato(y, codice)).vincitore, '');
  trascorri(45001);
  assert.equal((await stato(y, codice)).motivo, 'abbandono');
  assert.equal((await classifica(y)).mia.valore, 1016);
});

test('Il rientro prima del limite fa ripartire i 45 secondi dall’ultimo contatto', async t => {
  const {x, y, abbina, stato, trascorri} = await banco(t);
  const {codice} = await abbina();
  trascorri(44000);
  assert.equal((await stato(x, codice)).vincitore, '');
  trascorri(44000);
  assert.equal((await stato(y, codice)).vincitore, '');
  trascorri(1001);
  assert.equal((await stato(y, codice)).vincitore, y.nick);
});

test('In Classica una soluzione arrivata dopo il limite non trasforma l’abbandono in vittoria con monete', async t => {
  const {y, x, api, st, abbina, trascorri} = await banco(t);
  const {codice, enigma, enigmaDati} = await abbina(true);
  trascorri(45001);
  const {duello} = await api(y, 'duello-mossa', {codice, risolta: true, tentativi: 1, parola: enigmaDati?.parola ?? enigmi.get(enigma).parola});
  assert.equal(duello.motivo, 'abbandono');
  assert.equal(duello.vincitore, y.nick);
  for (const g of [x, y]) {
    const eco = await st.get('eco:' + g.id);
    assert.equal(eco.duelliClass, 0);
    assert.equal(eco.monete, 0);
  }
});
