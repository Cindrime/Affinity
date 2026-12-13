import assert from 'node:assert/strict';
import test from 'node:test';
import {crea, storage} from './ambiente.mjs';
import {MONETE_MAX, RATING_INIZIALE, RATING_MAX, TETTO_MONETE_PARTITE_GIORNO} from '../eco/config.js';
import {anteprimaMigrazione, cronologia, muovi} from '../eco/ledger.js';

const ora = Date.parse('2026-12-12T12:00:00Z');

async function economiaAttiva(a) {
  const admin = await a.giocatore('qa_admin', {admin: true});
  const {status} = await a.chiama('/api/gestione/economia', {
    token: admin.token, corpo: {scritture: true, conferma: 'ATTIVA', nota: 'prova locale'},
  });
  assert.equal(status, 200);
}

test('il registro riporta i crediti effettivi al limite di saldo e XP', async () => {
  const st = storage();
  await st.put('eco:prova', {v: 1, monete: MONETE_MAX - 2, xp: Number.MAX_SAFE_INTEGER - 3, rating: RATING_INIZIALE, seq: 1});
  const movimento = {chiave: 'premio-prova', tipo: 'partita', monete: 20, xp: 100};
  const r = await muovi(st, 'prova', movimento, ora);
  assert.equal(r.eco.monete, MONETE_MAX);
  assert.equal(r.eco.xp, Number.MAX_SAFE_INTEGER);
  assert.equal(r.voce.monete, 2);
  assert.equal(r.voce.xp, 3);
  const replay = await muovi(st, 'prova', movimento, ora);
  assert.equal(replay.duplicato, true);
  assert.deepEqual(await cronologia(st, 'prova'), [r.voce]);
});

test('la migrazione normalizza XP e i movimenti ignorano un rating non finito', async () => {
  const st = storage();
  await st.put('d:prova', {dati: {nativa: {monete: 0, punti: Number.MAX_VALUE}}});
  assert.equal((await anteprimaMigrazione(st, 'prova')).xp, Number.MAX_SAFE_INTEGER);
  const senzaRating = await muovi(st, 'prova', {chiave: 'rating-incompleto', tipo: 'duello', ratingA: NaN}, ora);
  assert.equal(senzaRating.eco.rating, RATING_INIZIALE);
  assert.equal(senzaRating.eco.duelliClass, 0);
  assert.equal(senzaRating.voce.rating, undefined);
  const rating = await muovi(st, 'prova', {chiave: 'rating-calcolato', tipo: 'duello', ratingA: RATING_MAX + 10}, ora);
  assert.equal(rating.eco.rating, RATING_MAX);
  assert.equal(rating.eco.duelliClass, 1);
});

for (const [rotta, corpo] of [
  ['/api/acc/partita-esito', {partita: 'partita-prova', enigma: 'prova', tentativi: 2, indizi: 1, secondi: 20, risolta: true}],
  ['/api/acc/movimento', {chiave: 'movimento-prova', voce: 'minigioco', monete: 5}],
]) {
  test(`${rotta}: risposta, saldo e cronologia concordano sul credito vicino al tetto`, async () => {
    const a = crea();
    await economiaAttiva(a);
    const g = await a.giocatore('giocatore', {monete: MONETE_MAX - 1, saldoServer: true});
    const r = await a.chiama(rotta, {token: g.token, corpo});
    assert.equal(r.status, 200);
    assert.equal(r.j.monete, 1);
    assert.equal(r.j.saldo.monete, MONETE_MAX);
    const economia = (await a.chiama('/api/acc/economia', {token: g.token})).j;
    assert.equal(economia.cronologia[0].monete, 1);
    assert.equal(economia.regole.tettoMonetePartiteGiorno, TETTO_MONETE_PARTITE_GIORNO);
  });
}

test('archivio senza partite ed errore del saldo hanno una risposta esplicita', async () => {
  const a = crea();
  const archivio = await a.chiama('/api/daily/archivio');
  assert.equal(archivio.status, 200);
  assert.deepEqual(archivio.j.giorni, []);
  await economiaAttiva(a);
  const g = await a.giocatore('giocatore');
  const r = await a.chiama('/api/acc/movimento', {
    token: g.token, corpo: {chiave: 'cornice-prova', voce: 'spesa:cornice', monete: 1},
  });
  assert.equal(r.status, 402);
  assert.equal(r.j.saldo, 0);
  assert.ok(r.j.errore.trim(), 'l’errore deve contenere un messaggio');
});

test('la rotta binaria di affinità usa lo stato HTTP per le richieste senza parola', async () => {
  const r = await crea().chiama('/api/affinita/riga');
  assert.equal(r.status, 400);
  assert.equal(r.j, null, 'il contratto binario non promette un errore JSON');
});
