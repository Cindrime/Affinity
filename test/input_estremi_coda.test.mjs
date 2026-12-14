import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import config from '../eco/dimensione_corpo.json' with {type:'json'};

const casi = ['a'.repeat(10000), '🧑🏽‍🚀'.repeat(1501), 'e\u0301'.repeat(1501), '\u200f\u0000'.repeat(1501)];
for (const rotta of ['parere','segnala-problema','profilo']) {
  test('Lunghezza e Unicode in '+rotta,async t=>{
    t.mock.method(globalThis,'fetch',async()=>{throw Error('Rete disattivata')});
    const a=crea();
    const {token}=await a.giocatore('provadati');
    const campo=rotta==='profilo'?'nick':'testo';
    for (const testo of casi) {
      const {status,j}=await a.chiama('/api/acc/'+rotta,{token,corpo:{[campo]:testo}});
      assert.equal(status,400);
      assert.deepEqual(j,{errore:'testo_troppo_lungo',campo,massimo:campo==='nick'?16:1500});
    }
  });
}

test('Disponibilità nick senza ripetere il valore non valido',async()=>{
  const a=crea();
  for (const nick of casi) {
    const {status,j}=await a.chiama('/api/acc/nick?n='+encodeURIComponent(nick));
    assert.equal(status,200);
    assert.equal(j.libero,false);
    assert.ok(j.motivo.length<200);
  }
});

test('Il limite in byte precede la validazione dei campi',async()=>{
  const a=crea();
  const testo='💬'.repeat(Math.ceil(config.massimoByte/4));
  for (const rotta of ['nick','parere','segnala-problema']) {
    const {status,j}=await a.chiama('/api/acc/'+rotta,{corpo:{testo}});
    assert.equal(status,413);
    assert.deepEqual(j,{errore:'corpo_troppo_grande'});
  }
});
