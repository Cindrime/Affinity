import { test } from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';

async function classifica(app, giocatore, parametri) {
  const { status, j } = await app.chiama('/api/acc/classifica', {
    token: giocatore.token, corpo: parametri,
  });
  assert.equal(status, 200);
  return j;
}

for (const [tipo, prefisso] of [
  ['duelli', 'de:'], ['livello', 'el:'], ['settimana', 'pw:2027-01:'], ['mese', 'pm:2027-01:'],
]) {
  test('Posizione, righe e totale coincidono anche con profili nascosti · ' + tipo, async t => {
    t.mock.timers.enable({ apis: ['Date'], now: Date.parse('2027-01-05T12:00Z') });
    const app = crea(), st = app.U.ctx.storage;
    const io = await app.giocatore('orione');
    const righe = [
      ['altair', {}], ['sospeso', { bloccato: true }], ['prova', { prova: true }],
      ['assente', null], ['milo', {}], [io.id, null], ['vega', {}],
    ];
    for (const [i, [id, profilo]] of righe.entries()) {
      if (profilo) await st.put('u:' + id, { nick: id, ...profilo });
      await st.put(prefisso + id, 1500 - i);
    }
    await st.put('am:' + io.id, ['altair', 'sospeso', 'prova', 'assente']);
    const verifica = (r, nomi, pos) => {
      assert.equal(r.totale, nomi.length);
      assert.deepEqual(r.mia, pos == null ? null : { pos, valore: 1495 });
      assert.deepEqual(r.classifica.map(x => [x.nick, x.pos, x.io]),
        nomi.map((nick, i) => [nick, i + 1, nick === io.nick]));
    };
    verifica(await classifica(app, io, { tipo }), ['altair', 'milo', io.nick, 'vega'], 3);
    verifica(await classifica(app, io, { tipo, ambito: 'amici' }), ['altair', io.nick], 2);
    for (const [id] of righe) app.U.fasceGiocatori.dichiara(id, id === 'altair' ? 'Asia/Tokyo' : 'Europe/Rome');
    const regionale = await classifica(app, io, { tipo, ambito: 'regione', fuso: 'Europe/Rome' });
    assert.equal(regionale.ambito, 'regione');
    verifica(regionale, ['milo', io.nick, 'vega'], 2);

    // Nessun rinnovo della cache dei punti tra un cambio di visibilità e l'altro.
    await st.put('u:altair', { nick: 'altair', bloccato: true });
    verifica(await classifica(app, io, { tipo }), ['milo', io.nick, 'vega'], 2);
    await st.put('u:' + io.id, { ...await st.get('u:' + io.id), prova: true });
    verifica(await classifica(app, io, { tipo }), ['milo', 'vega'], null);
  });
}

test('Più pagine, posizione fuori pagina, profili assenti e club caricati solo per le righe mostrate', async () => {
  const app = crea(), io = await app.giocatore('sirio'), st = app.U.ctx.storage;
  const visibili = [];
  for (let n = 0; n < 300; n++) {
    const id = 'astro' + n;
    await st.put('el:' + id, 1800 - n);
    if (n % 5 === 0) continue;
    await st.put('u:' + id, { nick: id });
    await st.put('ucl:' + id, 'Stelle');
    visibili.push(id);
  }
  await st.put('cl:stelle', { sigla: 'STE' });
  await st.put('el:' + io.id, 1000);
  visibili.push(io.nick);

  const get = st.get;
  let club = 0;
  st.get = async chiavi => {
    const lista = Array.isArray(chiavi) ? chiavi : [chiavi];
    assert.ok(lista.length <= 128);
    club += lista.filter(k => k.startsWith('ucl:astro')).length;
    return get(chiavi);
  };
  for (const inizio of [0, 100, 200, 300]) {
    const r = await classifica(app, io, { tipo: 'livello', inizio });
    const nomi = visibili.slice(inizio, inizio + 100);
    assert.deepEqual(r.mia, { pos: 241, valore: 1000 });
    assert.equal(r.totale, 241);
    assert.deepEqual(r.classifica.map(x => [x.pos, x.nick, x.sigla]),
      nomi.map((nick, i) => [inizio + i + 1, nick, nick === io.nick ? '' : 'STE']));
  }
  assert.equal(club, 240);
});

test('Stagione e INFINITY premiano i posti visibili, inclusi i limiti 10/11, 20/21 e 100/101', async t => {
  t.mock.timers.enable({ apis: ['Date'], now: Date.parse('2027-01-31T23:00Z') });
  const a = crea(), st = a.U.ctx.storage;
  const esclusi = [];
  for (let i = 0; i < 130; i++) {
    // Oltre il primo blocco di lettura devono rimanere altri posti da assegnare.
    const id = 'ombra' + i;
    esclusi.push(id);
    if (i % 3 !== 2) await st.put('u:' + id, { nick: id, bloccato: i % 3 === 0, prova: i % 3 === 1 });
    await st.put('pm:2027-01:' + id, 500 - i);
    await st.put('gi:' + id, true);
  }
  for (let i = 1; i <= 101; i++) {
    const id = 'stella' + i;
    await st.put('u:' + id, { nick: id });
    await st.put('pm:2027-01:' + id, 300 - i);
    if (i > 1) await st.put('gi:' + id, true);
  }
  for (let giro = 0; giro < 2; giro++) {
    await a.U.chiudiStagione();
    await a.U.chiudiMeseInfinity();
  }
  for (const id of esclusi) assert.equal(await st.get('r:' + id), undefined);
  for (let i = 1; i <= 101; i++) {
    const regali = await st.get('r:stella' + i) || [];
    const attesi = [];
    if (i <= 100) attesi.push(i === 1 ? 1000 : i <= 10 ? 400 : 100);
    if (i > 1 && i <= 21) attesi.push(i <= 11 ? 500 : 250);
    assert.deepEqual(regali.map(r => r.monete), attesi, 'posto ' + i);
    if (i <= 100) assert.ok(regali[0].messaggio.includes(' ' + i + '° posto'));
    if (i > 1 && i <= 21) assert.ok(regali[1].messaggio.includes(' ' + (i - 1) + '° posto'));
  }
});

for (const [metodo, chiusura, importi] of [
  ['chiudiStagione', 'sgChiusa:2027-01', [1000, 400, 400]],
  ['chiudiMeseInfinity', 'miChiuso:2027-01', [500, 500, 500]],
]) {
  test(metodo + ' riparte dopo un errore e resiste a due richieste concorrenti', async t => {
    t.mock.timers.enable({ apis: ['Date'], now: Date.parse('2027-02-01T10:00Z') });
    const a = crea(), st = a.U.ctx.storage, utenti = [];
    await st.put('cfg:eco', { scritture: true });
    for (let i = 0; i < importi.length; i++) {
      const u = await a.giocatore('stella' + i, { monete: 120, saldoServer: true });
      utenti.push(u.id);
      await st.put('gi:' + u.id, true);
      await st.put('pm:2027-01:' + u.id, 100 - i);
    }
    const consegna = a.U.regalo.bind(a.U);
    a.U.regalo = async (id, dati) => {
      if (id === utenti[1]) throw new Error('interruzione simulata');
      return consegna(id, dati);
    };
    await assert.rejects(a.U[metodo](), /interruzione simulata/);
    assert.equal((await st.get('r:' + utenti[0])).length, 1);
    assert.equal(await st.get('r:' + utenti[1]), undefined);
    assert.notEqual(await st.get(chiusura), true);

    a.U.regalo = consegna;
    await Promise.all([a.U[metodo](), a.U[metodo]()]);
    await a.U[metodo]();
    assert.equal(await st.get(chiusura), true);
    for (const [i, id] of utenti.entries()) {
      const posta = await st.get('r:' + id);
      assert.deepEqual(posta.map(r => r.monete), [importi[i]]);
      assert.equal(posta[0].accreditato, true);
      assert.equal((await st.get('eco:' + id)).monete, 120 + importi[i]);
    }
  });
}
