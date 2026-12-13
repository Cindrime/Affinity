import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('salute pubblica solo le revisioni e il timestamp UTC più recente valido', async()=>{
  const a=crea();
  const quando='2026-12-12T20:45:00.000Z';
  a.env.ARCHIVIO={idFromName:n=>n,get:()=>({fetch:async()=>Response.json({backup:[
    {quando:'2026-12-13T21:00:00.000Z',errori:['privato']},
    {quando,chiavi:{utenti:12345},data:'privato'},
    {quando:'2026-12-10T12:00:00.000Z'},
    {quando:'2026-12-31T12:00:00.000Z privato'},null
  ]})})};
  const {status,j}=await a.chiama('/salute');
  assert.equal(status,200);
  assert.equal(j.ultimoBackup,quando);
  assert.equal(Object.keys(j.versioniDati).length,7);
  for(const v of Object.values(j.versioniDati)) assert.match(String(v),/^([a-f0-9]{16}|[1-9]\d*)$/);
  assert.doesNotMatch(JSON.stringify(j),/privato|chiavi|utenti|errori|indizi/);
  assert.equal((await a.chiama('/salute',{metodo:'HEAD'})).j,null);
});
test('nessuna data inventata quando il backup manca o non risponde',async()=>{
  const a=crea();
  for(const fetch of [async()=>Response.json({backup:[]}),async()=>{throw Error('privato')}]) {
    a.env.ARCHIVIO={idFromName:n=>n,get:()=>({fetch})};
    const {j}=await a.chiama('/salute');
    assert.equal(j.ultimoBackup,null);
    assert.doesNotMatch(JSON.stringify(j),/privato/);
  }
});
