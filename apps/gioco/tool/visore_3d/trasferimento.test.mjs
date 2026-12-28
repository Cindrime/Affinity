import assert from 'node:assert/strict';
import {readFileSync, readdirSync} from 'node:fs';
import test from 'node:test';
import {chunks, verifica} from './trasferimento.mjs';

const dir = new URL('../../assets/modelli3d/', import.meta.url);
const files = readdirSync(dir).filter(path => path.endsWith('.glb'));
const passo = 48 * 1024;
test('160 GLB, blocchi mobili identici ai dati originali e lettura binaria web', t => {
  assert.equal(files.length, 160);
  let totale = 0, codificato = 0, massimo = 0, maxBlocco = 0;
  for (const file of files) {
    const dati = readFileSync(new URL(file, dir));
    const glb = chunks(dati.length);
    totale += dati.length;
    const n = Math.ceil(dati.length / 3) * 4;
    codificato += n;
    massimo = Math.max(massimo, n);
    for (let i = 0; i < dati.length; i += passo) {
      const testo = dati.subarray(i, i + passo).toString('base64');
      maxBlocco = Math.max(maxBlocco, testo.length);
      glb.push(testo);
    }
    const buffer = glb.finish();
    assert.ok(dati.equals(Buffer.from(buffer)), file);
    verifica(buffer);
  }
  t.diagnostic(JSON.stringify({totale, codificato, massimo, maxBlocco}));
});

test('Rifiuta blocchi sovradimensionati, dati troncati e URL esterni', () => {
  for (const n of [0, 19, 3750001, NaN, 20.5]) assert.throws(() => chunks(n));
  const glb = chunks(20);
  assert.throws(() => glb.push('A'.repeat(65540)));
  assert.throws(() => glb.push('A'.repeat(44)));
  assert.throws(() => glb.finish());
  const bad = JSON.stringify({buffers: [{}], images: [{uri: 'https://example.invalid'}]});
  const a = new Uint8Array(20 + bad.length);
  const v = new DataView(a.buffer);
  for (const [i,value] of [0x46546c67,2,a.length,bad.length,0x4e4f534a].entries()) {
    v.setUint32(4*i, value, true);
  }
  a.set(new TextEncoder().encode(bad),20);
  assert.throws(() => verifica(a.buffer), /esterno/);
  assert.throws(() => verifica(a.buffer.slice(0, -1)));
  assert.throws(() => verifica(new ArrayBuffer(19)));
});
