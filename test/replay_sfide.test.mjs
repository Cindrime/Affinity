import test from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';
import { enigmi, percorsi } from '../eco/percorsi.js';
import { registra, concluso, attivo, record } from '../eco/replay_sfide.js';

test('La traccia del duello contiene solo record numerici, in ordine e a memoria limitata', () => {
  const d = {via: 1000, a: {id: 'x', best: 0}, b: {id: 'y', best: 0}};
  const mossa = (g, ora, best, risolta = false) => {
    const prima = record(d);
    Object.assign(g, {best, risolta});
    registra(d, ora, prima);
  };
  mossa(d.a, 1200, 0);
  mossa(d.a, 1241, 2.178);
  mossa(d.a, 1500, 2.178);
  assert.deepEqual(d.traccia, [[241, 218, 0]]);
  mossa(d.b, 1100, 23.55);
  assert.deepEqual(d.traccia[1], [241, 218, 2355]);
  for (let i = 0; i < 397; ++i) mossa(i % 2 ? d.b : d.a, 1800 + i, 25 + i/100);
  const oltre = structuredClone(d);
  mossa(d.b, 3000, 100, true);
  assert.deepEqual(concluso(d, 'x'), {});
  d.vincitore = 'Vega';
  assert.deepEqual(concluso(d, 'z'), {});
  assert.equal(d.traccia.length, 400);
  assert.deepEqual(concluso(d, 'y').replay.at(-1), [2000, 10000, 2896]);
  for (let i = 0; i < 101; ++i) {
    const prima = record(oltre);
    oltre.b.best = 31+i/100;
    registra(oltre, 3000+i, prima);
  }
  assert.equal(oltre.traccia, null);
  assert.deepEqual(concluso({...oltre, vincitore: 'Vega'}, 'x'), {});
});

test('Il replay non riparte dopo un buco e deve includere i record conclusivi', () => {
  const d = {via: 1000, a: {id: 'x', best: 23}, b: {id: 'y', best: 73}};
  const traccia = [[210,2300,0],[1500,2300,7300]];
  const aggiornata = {...d, traccia, vincitore: 'Vega', a: {...d.a, risolta: true}};
  assert.deepEqual(concluso(aggiornata, 'x'), {});
  for (const partita of [structuredClone(d), {...structuredClone(d), traccia: [[210, 2300, 0]]}]) {
    const prima = record(partita);
    partita.a.best = 81;
    registra(partita, 2950, prima);
    assert.equal(partita.traccia, null);
    const ultima = record(partita);
    partita.b.risolta = true;
    registra(partita, 3000, ultima);
    partita.vincitore = 'Vega';
    assert.deepEqual(concluso(partita, 'x'), {});
  }
});

test('Il manifesto resta indipendente da Raccolta e due richieste attendono la stessa lettura', async () => {
  let letture = 0, sblocca;
  const attesa = new Promise(resolve => sblocca = resolve);
  const a = crea({ASPETTO: {idFromName: () => 1, get: () => ({fetch: async () => {
    letture++;
    await attesa;
    return Response.json({regole: {'funzioni.replay_sfide': {valore: false}}});
  }})}});
  a.U.ecoCx = () => ({rac: async () => ({errore: 'temporaneo'})});
  const primo = a.U.poolV2(), secondo = a.U.poolV2().then(() => a.U.regolaReplay);
  await new Promise(resolve => setImmediate(resolve));
  assert.ok(!a.U._v2t);
  assert.equal(letture, 1);
  sblocca();
  await primo;
  assert.deepEqual(await secondo, {valore: false});
  await a.U.poolV2();
  assert.equal(letture, 1);
});

test('Se Aspetto risponde con errore il replay resta spento', async () => {
  const a = crea({ASPETTO: {idFromName: () => 1, get: () => ({
    fetch: async () => Response.json({errore: 'temporaneo'}, {status: 503})
  })}});
  a.U.ecoCx = () => ({rac: async () => null});
  await a.U.poolV2();
  assert.equal(attivo(a.U.regolaReplay, Date.now()), false);
});

test('Interruttore spento per una mossa o alla soluzione: la riattivazione non pubblica dati parziali', async () => {
  for (const spegniAllaFine of [false, true]) {
    const a = crea();
    const x = await a.giocatore('Vega'), y = await a.giocatore('Lyra');
    const api = async (u, r, corpo) => {
      const v = await a.chiama('/api/acc/' + r, {token: u.token, corpo});
      assert.equal(v.status, 200);
      return v.j.duello;
    };
    const {codice} = await api(x, 'duello-crea', {enigma: percorsi.classificata[0]});
    const d = await api(y, 'duello-entra', {codice});
    await api(x, 'duello-mossa', {codice, best: 23, tentativi: 1});
    await api(y, 'duello-mossa', {codice, best: 73, tentativi: 1});
    a.U.regolaReplay = {valore: false};
    if (!spegniAllaFine) {
      await api(x, 'duello-mossa', {codice, best: 84, tentativi: 2});
      a.U.regolaReplay = {valore: true};
    }
    const fine = await api(y, 'duello-mossa', {codice, tentativi: 2, best: 100,
      risolta: true, parola: enigmi.get(d.enigma).parola});
    assert.equal(fine.vincitore, fine.io.nick);
    assert.ok(!('replay' in fine));
    a.U.regolaReplay = {valore: true};
    assert.ok(!('replay' in await api(x, 'duello-stato', {codice})));
  }
});

test('Senza una partita reale o con interruttore spento non si genera un replay', () => {
  for (const b of [undefined, {rivale: true}, {bot: true}]) {
    const d = {via: 10, a: {best: 53.46}, b};
    registra(d, 30);
    assert.ok(!d.traccia);
  }
  const ora = Date.parse('2026-03-08');
  assert.equal(attivo({valore: false}, ora), false);
  assert.equal(attivo({valore: false, dal: '2026-03-09'}, ora), true);
  assert.equal(attivo({valore: false, al: '2026-03-08'}, ora), true);
  assert.equal(attivo({valore: false, dal: '2026-03-08', al: '2026-03-09'}, ora), false);
});

for (const rotta of ['duello-crea', 'duello-cerca', 'duello-classica-cerca']) {
  test(rotta + ': due mosse simultanee, poll e replay speculare solo dopo conferma', async () => {
    const a = crea();
    const x = await a.giocatore('Vega'), y = await a.giocatore('Lyra');
    const api = async (u, r, corpo) => {
      const v = await a.chiama('/api/acc/' + r, {token: u.token, corpo});
      assert.equal(v.status, 200, r + ' ' + JSON.stringify(v.j));
      return v.j.duello;
    };
    const enigma = percorsi[rotta.includes('classica') ? 'classica' : 'classificata'][0];
    const {codice} = await api(x, rotta, {enigma});
    const d = await api(y, rotta === 'duello-crea' ? 'duello-entra' : rotta, {codice, enigma});
    assert.equal(d.codice, codice);
    const risposte = await Promise.all([
      api(x, 'duello-mossa', {codice, best: 45.7, tentativi: 1, parola: 'riservato'}),
      api(y, 'duello-mossa', {codice, best: 32, tentativi: 1}),
      api(x, 'duello-stato', {codice}),
    ]);
    const stato = await api(x, 'duello-stato', {codice});
    assert.equal(stato.io.best, 45.7);
    assert.equal(stato.avversario.best, 32);
    for (const risposta of [...risposte, stato]) {
      assert.ok(!('replay' in risposta) && !('traccia' in risposta));
    }
    const fine = await api(y, 'duello-mossa', {
      codice, tentativi: 2, best: 100, risolta: true, parola: enigmi.get(d.enigma).parola,
    });
    const vista = await api(x, 'duello-stato', {codice});
    assert.equal(fine.vincitore, fine.io.nick);
    assert.equal(fine.replay.length, 3);
    assert.deepEqual(vista.replay, fine.replay.map(([ms, b, a]) => [ms, a, b]));
    assert.deepEqual(vista.replay.at(-1).slice(1), [4570, 10000]);
    assert.ok(vista.replay.every((r, i) => r.length === 3 && r.every(Number.isInteger) &&
      r[0] >= (vista.replay[i-1]?.[0] ?? 0)));
    const salvato = await a.U.ctx.storage.get('dl:' + codice);
    assert.ok(!JSON.stringify(salvato).includes('riservato'));
    a.U.regolaReplay = {valore: false};
    assert.ok(!('replay' in await api(x, 'duello-stato', {codice})));
  });
}
