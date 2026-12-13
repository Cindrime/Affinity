// Carica il motore di affinità come lo usa il Worker (stessi file, stesso codice).
import { readFileSync } from 'node:fs';
import { gunzipSync } from 'node:zlib';
import { indicizza } from '../../eco/affinita.js';
const radice = new URL('../../', import.meta.url);
const file = p => readFileSync(new URL(p, radice));
export function caricaModello() {
  return indicizza(file('apps/gioco/assets/dati/vocabolario.txt').toString('utf8'),
    JSON.parse(file('data/affinita/extra.json')), new Int8Array(file('apps/gioco/assets/dati/vettori.bin')),
    new Int8Array(file('data/affinita/vettori-extra.bin')));
}
const frammenti = new Map();
export function frammento(n) {
  if (!frammenti.has(n)) frammenti.set(n, JSON.parse(gunzipSync(file('data/affinita/' + n + '.gz'))));
  return frammenti.get(n);
}
export const evidenze = (modello, parola) => frammento(modello.indice.get(parola) % 64)[parola] || [];
