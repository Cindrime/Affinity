// Daily in 6 lingue (7/12/2026): un enigma di Surrexi solo italiano non è mai il Daily di tutti.
// Senza un enigma completo in 6 lingue il server non manda enigma e le app usano quello del catalogo (tradotto).
import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

const indizi = ['uno', 'due', 'tre', 'quattro', 'cinque'];
const sei = (parola) => Object.fromEntries(['it', 'en', 'es', 'pt', 'fr', 'de'].map((l) => [l, {accettate: [parola + '-' + l], indizi}]));

async function metti(a, n, v) {
  a.R.ctx.waitUntil ??= () => {}; // le spiegazioni del Daily si scrivono in sottofondo
  await a.R.ctx.storage.put('q:' + String(n).padStart(9, '0'), {id: 'aehtra-' + n, difficolta: 'normal', stato: 'ok', indizi, creato: '2026-11-01T00:00:00Z', ...v});
}
const daily = async (a, p = '/api/daily') => (await a.R.fetch(new Request('https://x' + p))).json();
const esito = async (a, corpo) => (await a.R.fetch(new Request('https://x/api/daily/esito', {method: 'POST', body: JSON.stringify(corpo)}))).json();

test('Daily: solo enigmi in 6 lingue; un solo italiano non esce', async () => {
  const a = crea();
  await metti(a, 1, {parola: 'matita'});
  await metti(a, 2, {parola: 'ombrello', lingue: sei('ombrello')});
  const j = await daily(a);
  assert.equal(j.enigma?.id, 'aehtra-2', 'il Daily è quello in 6 lingue');
  assert.ok(j.enigma.lingue.de, 'con le traduzioni');
});

test('Daily: senza enigmi in 6 lingue il server non ne manda (le app usano il catalogo)', async () => {
  const a = crea();
  await metti(a, 1, {parola: 'matita'});
  const j = await daily(a);
  assert.equal(j.enigma, null);
  // nessun «enigma diverso»: l'app gioca il Daily del catalogo
  const r = await esito(a, {chi: '@prova', enigma: 'gen-catalogo', risolta: true, indizi: 2, tentativi: 4, secondi: 60});
  assert.equal(r.sospetto, '');
});

test('Daily già scelto ieri sera solo in italiano: oggi non si manda, archivio lo salta', async () => {
  const a = crea();
  await metti(a, 7, {parola: 'matita'});
  const st = a.R.ctx.storage;
  const oggi = (await daily(a)).giorno;
  await st.put('dy:' + oggi, 'aehtra-7');
  const ieri = new Date(Date.parse(oggi + 'T12:00:00Z') - 86400000).toISOString().slice(0, 10);
  await st.put('dy:' + ieri, 'aehtra-7');
  assert.equal((await daily(a)).enigma, null, 'il Daily solo italiano non si manda');
  const arch = await daily(a, '/api/daily/archivio');
  assert.equal(arch.giorni.length, 0);
  const r = await esito(a, {chi: '@prova2', enigma: 'gen-catalogo', risolta: true, indizi: 2, tentativi: 4, secondi: 60});
  assert.equal(r.sospetto, '', 'chi gioca il Daily del catalogo non è sospetto');
});

test('Daily in 6 lingue: chi manda un altro enigma resta sospetto', async () => {
  const a = crea();
  await metti(a, 3, {parola: 'ombrello', lingue: sei('ombrello')});
  assert.equal((await daily(a)).enigma.id, 'aehtra-3');
  const r = await esito(a, {chi: '@prova3', enigma: 'gen-altro', risolta: true, indizi: 2, tentativi: 4, secondi: 60});
  assert.match(r.sospetto, /enigma diverso/);
});
