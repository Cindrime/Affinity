// Caldo/freddo nelle altre lingue: i motori in data/motore/<xx> e la formula condivisa con l'app.
import test from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {percentualeLingua, fileMotore, percentualeDaPosizione, LINGUE_MOTORE} from '../eco/motore_lingue.js';
import {enigmi, inLingua} from '../eco/percorsi.js';

const env = {ASSETS: {fetch: async (r) => {
  try { return new Response(await readFile(new URL('..' + new URL(r.url).pathname, import.meta.url))); }
  catch { return new Response('no', {status: 404}); }
}}};

test('la scala: vicine in alto, lontane in basso', () => {
  assert.equal(percentualeDaPosizione(0, 80000), 99.9);
  assert.ok(percentualeDaPosizione(10, 80000) > 85);
  assert.ok(percentualeDaPosizione(40000, 80000) < 10);
});

test('caldo/freddo in tedesco, inglese, spagnolo, portoghese e francese', async () => {
  const prove = {de: ['regenschirm', 'sonnenschirm', 'kartoffel'], en: ['umbrella', 'parasol', 'tractor'],
    es: ['paraguas', 'sombrilla', 'filosofía'], pt: ['vulcão', 'erupção', 'sapato'], fr: ['volcan', 'éruption', 'chaussure']};
  for (const [l, [sol, vicina, lontana]] of Object.entries(prove)) {
    const a = await percentualeLingua(env, l, sol, vicina), b = await percentualeLingua(env, l, sol, lontana);
    assert.ok(a > 50 && a > b + 20, `${l}: ${vicina} ${a} contro ${lontana} ${b}`);
  }
  assert.equal(await percentualeLingua(env, 'it', 'cane', 'gatto'), null);
});

test('ogni soluzione tradotta del catalogo ha il suo vettore', async () => {
  for (const l of LINGUE_MOTORE) {
    const senza = [];
    for (const e of enigmi.values()) {
      const v = inLingua(e, l);
      if (v === e) continue;
      if (await percentualeLingua(env, l, v.parola, v.parola) == null) senza.push(v.parola);
    }
    assert.deepEqual(senza, [], l);
  }
});

test('i file del motore si scaricano da /api/motore', async () => {
  const r = await fileMotore(env, '/api/motore/de/vettori.bin');
  assert.equal(r.status, 200);
  assert.ok((await r.arrayBuffer()).byteLength > 10e6);
  assert.equal((await fileMotore(env, '/api/motore/it/vettori.bin')).status, 404);
  assert.equal((await fileMotore(env, '/api/motore/de/../x')).status, 404);
});
