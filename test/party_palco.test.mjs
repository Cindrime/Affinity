import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { runInNewContext } from 'node:vm';

const file = nome => readFileSync(new URL('../' + nome, import.meta.url));
function carica(...nomi) {
  const window = {};
  for (const nome of nomi) {
    runInNewContext(file('party/' + nome).toString(), {
      window, matchMedia: () => ({ matches: true }),
    });
  }
  return window;
}

test('Palco TV · ogni evento ha il testo, due incisioni e le rispettive pose', () => {
  const { regiaParty, battuteMira, gestiMira } = carica('palco/gesti.js', 'regia.js');
  const eventi = Object.keys(regiaParty.copione).sort();
  assert.ok(eventi.length >= 29);
  assert.deepEqual(Object.keys(battuteMira).sort(), eventi);
  const clip = eventi.flatMap(tipo => [tipo + '1', tipo + '2']).sort();
  assert.deepEqual(Object.keys(gestiMira).sort(), clip);
  assert.deepEqual(readdirSync(new URL('../party/voci/', import.meta.url)).filter(s => s.endsWith('.mp3')).sort(), clip.map(id => id + '.mp3'));
  for (const id of clip) {
    const voce = file('party/voci/' + id + '.mp3');
    assert.ok(voce.length > 2000 && (voce[0] === 255 || voce.toString('ascii', 0, 3) === 'ID3'), id);
    const pose = gestiMira[id];
    assert.ok(pose.length > 60 && pose.length % 4 === 0 && pose.some(x => x > 0), id);
  }
  const modello = file('party/palco/mira.glb');
  assert.equal(modello.toString('ascii', 0, 4), 'glTF');
  assert.equal(modello.readUInt32LE(8), modello.length);
  assert.equal(file('party/palco/mira.webp').toString('ascii', 8, 12), 'WEBP');
});

test('Palco TV · la regia passa dai brani in sala al finale con le tracce incluse', () => {
  const { brano } = carica('palco/musica.js').colonnaParty;
  const serate = JSON.parse(file('party/formati.json')).serate;
  const brani = new Set(serate.flatMap(s => s.round.map(round => brano({fase:'gioco', round, numeroRound:1, totale:5}))));
  for (const fase of ['attesa', 'fine', 'ricordi']) brani.add(brano({fase}));
  brani.add(brano({fase:'gioco', numeroRound:5, totale:5}));
  assert.equal(brani.size, 10);
  for (const titolo of brani) assert.equal(file('musica/' + titolo + '.m4a').toString('ascii', 4, 8), 'ftyp', titolo);
});
