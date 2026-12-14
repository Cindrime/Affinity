import test from 'node:test';
import assert from 'node:assert/strict';
import dati from '../eco/legami_editoriali.json' with {type:'json'};
import {legamiEditoriali} from '../strumenti/legami_editoriali_5a.mjs';

test('Il controllo conserva le relazioni originali',()=>{
  const copia = structuredClone(dati);
  assert.deepEqual(legamiEditoriali(copia),dati);
});

test('Il lettore delle percentuali rifiuta versioni assenti, discordanti o future',()=>{
  for (const v of [undefined,null,true,'1',0,2]) {
    assert.throws(()=>legamiEditoriali({...dati,version:v}),/Versione/);
    assert.throws(()=>legamiEditoriali({...dati,versione:v}),/Versione/);
  }
});

test('Una pista non può sostituire una relazione prima della verifica delle note',()=>{
  const pisteSolo={a:{b:'uso'}};
  const base={version:1,pisteSolo,relazioni:{a:{}},vicinanzeSolo:{a:{b:[1,2,3,4,'nota']}}};
  for (const difetto of [{relazioni:{}},{relazioni:null},{pisteSolo:{a:[]}},
      {vicinanzeSolo:{a:{b:[1,2,3,4,'  ']}}},{vicinanzeSolo:{}}]) {
    assert.throws(()=>legamiEditoriali({...base,...difetto}));
    assert.deepEqual(base.relazioni,{a:{}});
  }
});
