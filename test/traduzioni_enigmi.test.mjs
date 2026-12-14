// Traduzioni di Mira degli enigmi approvati solo in italiano (14/12/2026): l'enigma resta approvato,
// si aggiungono solo lingue mancanti e valide, l'admin può toglierle, le fallite non si richiedono.
import test from 'node:test';
import assert from 'node:assert/strict';
import * as T from '../eco/traduzioni_enigmi.js';
import { completoIn6 } from '../eco/raccolta.js';

function memoria(iniziale) {
  const m = new Map(Object.entries(iniziale));
  return {
    m,
    get: async (k) => structuredClone(m.get(k)),
    put: async (k, v) => { m.set(k, structuredClone(v)); },
    list: async ({ prefix }) => new Map([...m].filter(([k]) => k.startsWith(prefix)).sort()),
  };
}
const ind = ['uno a', 'due b', 'tre c', 'quattro d', 'cinque e'];
const vers = (p) => ({ accettate: [p], indizi: ind.map((x) => x + ' ' + p), spiegazioni: ind });

test('da tradurre: solo approvati internazionali con lingue mancanti', async () => {
  const st = memoria({
    'q:000000001': { id: 'aehtra-1', parola: 'giorno', forme: ['giorni'], indizi: ind, stato: 'ok' },
    'q:000000002': { id: 'aehtra-2', parola: 'mare', indizi: ind, stato: 'nuovo' },
    'q:000000003': { id: 'aehtra-3', parola: 'saudade', indizi: ind, stato: 'ok', portata: 'pt' },
  });
  const l = await T.daTradurre(st);
  assert.deepEqual(l.map((x) => x.id), ['aehtra-1']);
  assert.deepEqual(l[0].mancanti, ['en', 'es', 'pt', 'fr', 'de']);
});

test('aggiungi: lingue valide entrano, l\'enigma resta approvato e diventa completo in 6', async () => {
  const st = memoria({ 'q:000000001': { id: 'aehtra-1', parola: 'giorno', forme: ['giorni'], indizi: ind, stato: 'ok' } });
  const r = await T.aggiungi(st, { id: 'aehtra-1', lingue: { en: vers('day'), es: vers('día'), pt: vers('dia'), fr: vers('jour'), de: vers('tag') } });
  assert.deepEqual(r.aggiunte, ['en', 'es', 'pt', 'fr', 'de']);
  const v = st.m.get('q:000000001');
  assert.equal(v.stato, 'ok');
  assert.deepEqual(v.lingue.it.accettate, ['giorno', 'giorni']);
  assert.ok(completoIn6(v));
  assert.equal(st.m.get('qVersione'), 1);
  assert.equal((await T.daTradurre(st)).length, 0);
});

test('aggiungi: mai sovrascrive, rifiuta indizi sbagliati, segna le fallite', async () => {
  const st = memoria({ 'q:000000001': { id: 'aehtra-1', parola: 'giorno', indizi: ind, stato: 'ok', lingue: { en: vers('day') } } });
  const r = await T.aggiungi(st, { id: 'aehtra-1', lingue: { en: vers('daytime'), es: { accettate: ['día'], indizi: ['solo uno'] } }, fallite: { de: 'indizio 3 non regge' } });
  assert.deepEqual(r.aggiunte, []);
  assert.equal(r.rifiutate.en, "c'è già");
  assert.match(r.rifiutate.es, /indizi/);
  const v = st.m.get('q:000000001');
  assert.equal(v.lingue.en.accettate[0], 'day');
  assert.equal(v.traduzioneFallita.de.motivo, 'indizio 3 non regge');
  assert.deepEqual((await T.daTradurre(st))[0].mancanti, ['es', 'pt', 'fr']);
  assert.deepEqual((await T.daTradurre(st, { riprova: true }))[0].mancanti, ['es', 'pt', 'fr', 'de']);
});

test('aggiungi: solo enigmi approvati', async () => {
  const st = memoria({ 'q:000000002': { id: 'aehtra-2', parola: 'mare', indizi: ind, stato: 'nuovo' } });
  assert.equal((await T.aggiungi(st, { id: 'aehtra-2', lingue: { en: vers('sea') } })).status, 409);
  assert.equal((await T.aggiungi(st, { id: 'aehtra-99', lingue: {} })).status, 404);
});

test('togli e riepilogo', async () => {
  const st = memoria({ 'q:000000001': { id: 'aehtra-1', parola: 'giorno', indizi: ind, stato: 'ok' } });
  await T.aggiungi(st, { id: 'aehtra-1', lingue: { en: vers('day'), fr: vers('jour') } });
  assert.equal((await T.togli(st, { id: 'aehtra-1', lingua: 'en' })).ok, true);
  assert.equal((await T.togli(st, { id: 'aehtra-1', lingua: 'es' })).status, 400);
  const r = await T.riepilogo(st);
  assert.equal(r.per.en.tradotti, 0);
  assert.equal(r.per.fr.daMira, 1);
  assert.equal(r.fallite[0].lingua, 'en');
  assert.match(T.pagina(r, 'tok'), /Traduzioni degli enigmi/);
  assert.ok(!(await T.daTradurre(st))[0].mancanti.includes('en'), 'una lingua tolta dall\'admin non si rifà da sola');
});

test('da rivedere: almeno 3 lingue non riuscite; va bene così o indizi corretti dall\'admin', async () => {
  const st = memoria({
    'q:000000001': { id: 'aehtra-1', parola: 'gatto', indizi: ind, stato: 'ok' },
    'q:000000002': { id: 'aehtra-2', parola: 'delfino', indizi: ind, stato: 'ok' },
  });
  await T.aggiungi(st, { id: 'aehtra-1', lingue: { en: vers('cat') }, fallite: { es: 'x', pt: 'y', fr: 'z' } });
  await T.aggiungi(st, { id: 'aehtra-2', lingue: { en: vers('dolphin'), es: vers('delfín'), pt: vers('golfinho') }, fallite: { fr: 'x', de: 'y' } });
  let r = await T.riepilogo(st);
  assert.deepEqual(r.rivedere.map((x) => x.id), ['aehtra-1'], 'con 2 lingue non riuscite non è tra i peggiori');
  assert.match(T.pagina(r, 'tok'), /Da rivedere \(1\)/);
  assert.equal((await T.rivedi(st, { id: 'aehtra-1', azione: 'modifica', indizi: ['corto'] })).status, 400);
  const nuovi = ['Primo indizio nuovo', 'Secondo indizio nuovo', 'Terzo indizio nuovo', 'Quarto indizio nuovo', 'Quinto indizio nuovo'];
  assert.equal((await T.rivedi(st, { id: 'aehtra-1', azione: 'modifica', indizi: nuovi })).ok, true);
  const v = st.m.get('q:000000001');
  assert.deepEqual(v.indizi, nuovi);
  assert.equal(v.lingue.en, undefined, 'la traduzione fatta sui vecchi indizi si toglie');
  assert.deepEqual(v.lingue.it.indizi, nuovi);
  assert.deepEqual((await T.daTradurre(st)).find((x) => x.id === 'aehtra-1').mancanti, ['en', 'es', 'pt', 'fr', 'de']);
  r = await T.riepilogo(st);
  assert.equal(r.rivedere.length, 0);
  await T.aggiungi(st, { id: 'aehtra-2', fallite: { de: 'y' } });
  st.m.get('q:000000002').rivistoTraduzione = undefined;
  await T.aggiungi(st, { id: 'aehtra-2', fallite: { fr: 'x' } });
  assert.equal((await T.rivedi(st, { id: 'aehtra-2', azione: 'va_bene' })).ok, true);
  assert.equal(st.m.get('q:000000002').stato, 'ok');
});
