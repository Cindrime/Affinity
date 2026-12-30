import assert from 'node:assert/strict';
import test from 'node:test';
import {righeEnigmaMira} from '../eco/affinita_mira.js';

test('R15 integra Mira senza sovrascriverla e conserva il fallback delle stime', async () => {
  const env = {
    ASSETS: { async fetch(req) {
      const path = new URL(req.url).pathname;
      if (path.endsWith('/testa.json')) return Response.json({formato:1,lingua:'it',versione:'test',parti:128});
      if (path.endsWith('/catalogo.json')) return Response.json({prova:{it:'albero'}});
      if (path.includes('/mira-srv/')) return Response.json({prova:'\npino\t9600'});
      return Response.json({albero:'\nfoglia\t3200\nramo\t4400'});
    } }
  };
  const leggi = () => righeEnigmaMira(env,'it','prova');
  const prima = await leggi();
  assert.equal(prima,'\npino\t9600\nfoglia\t3200\nramo\t4400');
  env.ALLUSIVE_R15={async righe(lingua,soluzione){
    assert.equal(lingua,'it');
    assert.equal(soluzione,'albero');
    return '\npino\t4300\nfoglia\t5600\nnumero\t0';
  }};
  assert.equal(await leggi(),'\npino\t9600\nfoglia\t5600\nnumero\t0\nramo\t4400');
  env.ALLUSIVE_R15.righe=async()=>{throw Error('offline')};
  assert.equal(await leggi(),prima);
});

test('R15 separa le sei lingue anche per lo stesso identificativo e la stessa parola', async () => {
  const soluzioni = {it:'svizzera',en:'switzerland',es:'suiza',pt:'suíça',fr:'suisse',de:'schweiz'};
  const lingue = Object.keys(soluzioni);
  const env = {
    ASSETS: { async fetch(req) {
      const path = new URL(req.url).pathname;
      if (path.endsWith('/catalogo.json')) return Response.json({prova:soluzioni});
      return Response.json({});
    }},
    ALLUSIVE_R15: { async righe(l,soluzione) {
      assert.equal(soluzione,soluzioni[l]);
      return '\ntest\t'+(2301+lingue.indexOf(l));
    }}
  };
  for (const [i,l] of lingue.entries()) {
    assert.equal(await righeEnigmaMira(env,l,'prova'),'\ntest\t'+(2301+i));
  }
});
