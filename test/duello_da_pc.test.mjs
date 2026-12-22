// Chi gioca dal PC non deve fare prima i dieci enigmi di Solo (22/12/2026): anche col codice, nella rivincita e
// per le vittorie che sbloccano la Classificata, non solo quando crea o cerca il duello.
import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {enigmi, percorsi, percorsoUtente} from '../eco/percorsi.js';

const api = (a, u, rotta, corpo) => a.chiama('/api/acc/' + rotta, {token: u.token, corpo});

test('dal PC la vittoria in Classica conta per la Classificata e si entra nella rivincita', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const x = await a.giocatore('Primo', {esperto: false}), y = await a.giocatore('Secondo', {esperto: false});
  const enigma = percorsi.classica[0];
  const cerca = u => api(a, u, 'duello-classica-cerca', {enigma, pc: true});
  const {codice} = (await cerca(x)).j.duello;
  const attesa = await st.get('dl:' + codice); attesa.t -= 1000; await st.put('dl:' + codice, attesa);
  const d = (await cerca(y)).j.duello;
  assert.equal(d.codice, codice, 'stessa partita');
  const fine = await api(a, y, 'duello-mossa', {codice, risolta: true, parola: enigmi.get(d.enigma).parola, best: 100, tentativi: 2});
  assert.equal(fine.status, 200, JSON.stringify(fine.j));
  const p = await percorsoUtente(st, y.id);
  assert.equal(p.solo.length, 0);
  assert.equal(p.vittorie, 1);

  const invito = await api(a, x, 'duello-rivincita', {codice, enigma: percorsi.classica[1], pc: true});
  assert.equal(invito.status, 200, JSON.stringify(invito.j));
  const nuovo = {codice: invito.j.duello.codice};
  assert.equal((await api(a, y, 'duello-entra', nuovo)).status, 403, 'dal telefono serve ancora il percorso');
  const dentro = await api(a, y, 'duello-entra', {...nuovo, pc: true});
  assert.equal(dentro.status, 200, JSON.stringify(dentro.j));
  assert.equal(dentro.j.duello.iniziato, true);
});

test('dal PC la Classificata resta chiusa finché non si vince dieci volte in Classica', async () => {
  const a = crea();
  const x = await a.giocatore('Esperto'), y = await a.giocatore('Nuovo', {esperto: false});
  const c = await api(a, x, 'duello-crea', {enigma: percorsi.classificata[0]});
  assert.equal(c.status, 200, JSON.stringify(c.j));
  assert.equal((await api(a, y, 'duello-entra', {codice: c.j.duello.codice, pc: true})).status, 403);
});

test('sfidare un amico si può prima della Classificata: il duello è amichevole e il rating non cambia', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const x = await a.giocatore('Uno'), y = await a.giocatore('Due');
  for (const u of [x, y]) assert.ok((await percorsoUtente(st, u.id)).vittorie >= 10);
  await st.put('am:' + x.id, [y.id]); await st.put('am:' + y.id, [x.id]);
  const prima = await api(a, x, 'duello-invita', {nick: 'Due', enigma: percorsi.classificata[0]});
  assert.equal(prima.status, 200, JSON.stringify(prima.j));
  assert.equal(prima.j.duello.amichevole, undefined, 'tra due esperti conta per la Classificata');

  const z = await a.giocatore('Tre', {esperto: false});
  await st.put('am:' + x.id, [y.id, z.id]); await st.put('am:' + z.id, [x.id]);
  for (const [chi, altro] of [[z, 'Uno'], [x, 'Tre']]) {
    const r = await api(a, chi, 'duello-invita', {nick: altro, enigma: percorsi.classificata[1], pc: true});
    assert.equal(r.status, 200, JSON.stringify(r.j));
    assert.equal(r.j.duello.amichevole, true);
  }
});
