// Duelli senza ripetizioni (24/12/2026): il server ricorda gli enigmi già usciti a ogni giocatore.
import test from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';
import { enigmi, percorsi, enigmiV2 } from '../eco/percorsi.js';
import { scegli } from '../eco/duelli_vari.js';
import { INTERRUTTORI } from '../eco/interruttori.js';

const api = async (a, u, rotta, corpo) => {
  const r = await a.chiama('/api/acc/' + rotta, { token: u.token, corpo });
  assert.equal(r.status, 200, rotta + ' ' + JSON.stringify(r.j));
  return r.j.duello;
};
// Una partita dalla coda: x apre la ricerca, y entra.
async function partita(a, x, y, rotta, proposti = []) {
  const d = await api(a, x, rotta, { enigma: proposti[0] });
  const e = await api(a, y, rotta, { enigma: proposti[1] });
  assert.equal(e.codice, d.codice, 'stessa partita');
  assert.equal(e.iniziato, true);
  assert.equal((await api(a, x, 'duello-stato', { codice: d.codice })).enigma, e.enigma, 'stesso enigma per tutti e due');
  await a.U.ctx.storage.delete('dl:' + d.codice);
  return e.enigma;
}
const progressi = (a, u, nativa) => a.U.ctx.storage.put('d:' + u.id, { quando: '', dati: { nativa } });

for (const [nome, rotta, elenco] of [['Classica', 'duello-classica-cerca', 'classica'], ['Classificata', 'duello-cerca', 'classificata']])
  test(nome + ': 60 partite, 60 enigmi diversi anche se il telefono propone sempre lo stesso', async () => {
    const a = crea(), x = await a.giocatore('Uno'), y = await a.giocatore('Due');
    const id = percorsi[elenco][0], usciti = [];
    for (let i = 0; i < 60; i++) usciti.push(await partita(a, i % 2 ? x : y, i % 2 ? y : x, rotta, [id, id]));
    assert.equal(usciti[0], id, 'un enigma nuovo proposto dal telefono resta');
    assert.equal(new Set(usciti).size, 60);
  });

test('chi entra per secondo non ritrova un enigma già giocato con altri o in altre modalità', async () => {
  const a = crea(), x = await a.giocatore('Uno'), y = await a.giocatore('Due'), z = await a.giocatore('Tre');
  const [p, q, r] = percorsi.classica;
  await partita(a, y, z, 'duello-classica-cerca', [p]);
  await progressi(a, y, { risolti: [q], recenti: [r] });
  for (const gia of [p, q, r]) assert.notEqual(await partita(a, x, y, 'duello-classica-cerca', [gia]), gia);
});

test('contro un rivale e col codice l’enigma entra nella memoria; un duello annullato no', async () => {
  const a = crea(), st = a.U.ctx.storage, x = await a.giocatore('Uno'), y = await a.giocatore('Due');
  const [p, q, r] = percorsi.classica;
  let d = await api(a, x, 'duello-classica-cerca', { enigma: p });
  await api(a, x, 'duello-annulla', { codice: d.codice });
  assert.equal(await st.get('dvis:' + x.id), undefined);

  d = await api(a, x, 'duello-classica-cerca', { enigma: q });
  const v = await st.get('dl:' + d.codice); v.t -= 6000; await st.put('dl:' + d.codice, v);
  d = await api(a, x, 'duello-stato', { codice: d.codice });
  if (d.iniziato) assert.deepEqual(await st.get('dvis:' + x.id), [q]);
  else assert.fail('nessun rivale assegnato');

  const c = percorsi.classificata[0];
  await progressi(a, y, { recenti: [c, r] });
  d = await api(a, x, 'duello-crea', { enigma: c });
  assert.equal(d.enigma, c);
  const e = await api(a, y, 'duello-entra', { codice: d.codice });
  assert.notEqual(e.enigma, c);
  assert.ok(percorsi.classificata.includes(e.enigma), 'resta un enigma della Classificata');
  assert.equal((await api(a, x, 'duello-stato', { codice: d.codice })).enigma, e.enigma);
  assert.deepEqual(await st.get('dvis:' + y.id), [e.enigma]);
});

test('finiti i nuovi tornano solo quelli di più tempo fa; fermi ed esclusi mai', async () => {
  const mem = new Map(), st = { get: async (k) => mem.get(k), put: async (k, v) => { mem.set(k, v); } };
  const tutti = percorsi.classica;
  mem.set('dvis:u', [...tutti]);
  const vecchi = new Set(tutti.slice(0, 25));
  for (let i = 0; i < 200; i++) assert.ok(vecchi.has(await scegli(st, { classica: true, proposto: tutti.at(-1), uids: ['u'], varia: false })));
  mem.set('dvis:u', tutti.slice(2));
  for (let i = 0; i < 20; i++) assert.equal(await scegli(st, { classica: true, proposto: tutti[0], uids: ['u'], fermi: new Set([tutti[0]]), varia: false }), tutti[1]);
  assert.equal(await scegli(st, { classica: true, uids: ['u'], esclusi: [tutti[1]], varia: false }), tutti[0]);
});

test('due enigmi con la stessa parola contano come uno', async () => {
  const [p, q] = percorsi.classica;
  enigmiV2.set('aehtra-9101', { id: 'aehtra-9101', parola: enigmi.get(p).parola });
  try {
    const mem = new Map([['dvis:u', percorsi.classica.filter((id) => id !== q)]]);
    const st = { get: async (k) => mem.get(k) };
    for (let i = 0; i < 20; i++) assert.equal(await scegli(st, { classica: true, proposto: 'aehtra-9101', uids: ['u'] }), q);
  } finally { enigmiV2.delete('aehtra-9101'); }
});

test('interruttore spento: resta l’enigma proposto; account eliminato: la memoria sparisce', async () => {
  const v = INTERRUTTORI.find((x) => x.id === 'duelli-vari');
  assert.equal(v.predefinito, true);
  const a = crea(), st = a.U.ctx.storage, x = await a.giocatore('Uno'), y = await a.giocatore('Due');
  await st.put(v.chiave, { version: 1, attivo: false });
  const id = percorsi.classica[0];
  for (let i = 0; i < 3; i++) assert.equal(await partita(a, x, y, 'duello-classica-cerca', [id, id]), id);
  assert.ok(await st.get('dvis:' + x.id));
  assert.equal((await a.chiama('/api/acc/elimina-account', { token: x.token, corpo: { conferma: 'ELIMINA' } })).status, 200);
  assert.equal(await st.get('dvis:' + x.id), undefined);
});
