import test from 'node:test';
import assert from 'node:assert/strict';
import { gzipSync } from 'node:zlib';
import { crea } from './ambiente.mjs';

// Usiamo l'entry point del Worker con gli stessi percorsi HTTP dell'app.
// Il catalogo è quello reale, giocatori e saldi rimangono in memoria.
async function tavolo(t) {
  const a = crea();
  t.mock.timers.enable({ apis: ['Date'], now: a.orologio.ora });
  const st = a.U.ctx.storage;
  await st.put('cfg:eco', { scritture: true });
  const g = await a.giocatore('vega', { saldoServer: true });
  const api = async (rotta, corpo, utente = g) => {
    const r = await a.chiama('/api/acc/' + rotta, { token: utente.token, corpo });
    assert.equal(r.status, 200, rotta);
    return r.j;
  };
  // La 1.26.3 non manda l'ID partita nella richiesta di Lega.
  const fine = (dati, utente) => api('lega-partita', {
    quando: new Date().toISOString(), lingua: 'it', enigma: 'p006', parola: 'buco nero',
    risolta: true, tentativi: 1, indizi: 1, secondi: 12, elo: 1012, ...dati,
  }, utente);
  return { a, st, g, api, fine };
}

test('Un composto vale una volta anche tra versioni, lingue e grafie diverse', async t => {
  const { a, api, fine } = await tavolo(t);
  const altro = await a.giocatore('orione');
  const classifica = tipo => api('classifica', { tipo });
  assert.equal((await classifica('settimana')).mia, null);
  assert.equal((await fine({ parola: 'buco' })).contata, false);
  const prima = await fine({ parola: 'buconero' });
  assert.equal(prima.guadagno, 72); // 60 + 8 al primo tentativo + 4 per hard
  assert.equal(prima.posizioneDopo, 1);
  for (const [lingua, parola] of [['it', 'buco nero'], ['de', 'schwarzes loch'], ['en', 'black hole']]) {
    const r = await fine({ partita: 'nuova-' + lingua, lingua, parola, modo: 'daily' });
    assert.equal(r.guadagno, 0);
    assert.equal(r.motivo, 'già risolta questa settimana');
  }
  for (const tipo of ['settimana', 'mese']) {
    assert.deepEqual((await classifica(tipo)).mia, { pos: 1, valore: 72 });
  }
  assert.equal((await classifica('livello')).mia.valore, 1012);
  assert.equal((await api('lega', {})).membri[0].partite, 1);
  const esiti = await Promise.all([
    fine({}, altro),
    fine({ lingua: 'de', parola: 'schwarzes loch', partita: 'tedesca' }, altro),
  ]);
  assert.equal(esiti.filter(x => x.contata).length, 1);
  t.mock.timers.tick(7 * 86400000);
  assert.equal((await fine({})).guadagno, 72);
});

test('Le soluzioni salvate dal Worker precedente restano valide e si cancellano con il profilo', async t => {
  const { a, st, g, api, fine } = await tavolo(t);
  const altro = await a.giocatore('orione');
  const settimana = (await api('lega', {})).settimana;
  const prefisso = 'lgr:' + settimana + ':';
  const chiave = id => prefisso + id + ':buco nero';
  await st.put(chiave(g.id), 1);
  await st.put(chiave(altro.id), 1);
  const r = await fine({ lingua: 'de', parola: 'schwarzes loch' });
  assert.equal(r.guadagno, 0);
  assert.equal((await fine({ enigma: 'altro', parola: 'buco nero' })).guadagno, 0);
  const e = { enigma: 'aehtra-99009', parola: 'scogliera' };
  await a.R.ctx.storage.put('q:000099009', { ...e, id: e.enigma, stato: 'ok', indizi: ['a','b','c'] });
  assert.equal((await fine(e)).contata, true);
  assert.equal((await fine({ lingua: 'de', parola: 'schwarzes loch' })).guadagno, 0);
  await api('elimina-account', { conferma: 'ELIMINA' });
  assert.equal((await st.list({ prefix: prefisso + g.id + ':' })).size, 0);
  assert.equal(await st.get('lge:' + settimana + ':' + g.id), undefined);
  assert.equal(await st.get(chiave(altro.id)), 1);
});

test('Lo stesso Worker serve il dizionario esteso, le parole composte e le maratone TV', async () => {
  const a = crea();
  const dati = new Map([
    ['/data/composti/it.json', JSON.stringify({ versione: 'abc', voci: ['buco nero'] })],
    ['/data/parole/it/testa.json', JSON.stringify({ formato: 1, parti: 1 })],
    ['/data/parole/it/p0.txt.gz', gzipSync('\ngattaro\tgatto\n')],
  ]);
  a.env.ASSETS = { fetch: async req => {
    const file = dati.get(new URL(req.url).pathname);
    return file ? new Response(file) : new Response(null, { status: 404 });
  } };
  assert.equal((await a.chiama('/api/composti/it?v=abc')).status, 204);
  assert.deepEqual((await a.chiama('/api/composti/it')).j.voci, ['buco nero']);
  assert.equal((await a.chiama('/api/parola/it/gattaro')).j.somiglia, 'gatto');
  const cfg = (await a.chiama('/api/party/config')).j;
  for (const durata of [30, 60, 90]) {
    assert.ok(cfg.serate.some(x => x.id === 'maratona' + durata));
  }
});
