import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {enigmi} from '../eco/percorsi.js';

test('Consiglio spento, poi 120 giorni a cavallo del cambio di ora e del ciclo',async()=>{
  const a=crea(), path='/api/enigma-consigliato';
  const leggi=async()=>(await a.chiama(path)).j;
  assert.deepEqual(await leggi(),{version:1,attivo:false});
  await a.U.ctx.storage.put('cfg:enigma-consigliato',{version:1,attivo:true});
  const visti=[];
  for(let i=0;i<120;i++){
    a.orologio.ora=Date.parse('2027-03-01T12:00Z')+i*86400000;
    const x=await leggi();
    assert.deepEqual(Object.keys(x).sort(),['attivo','giorno','id','version']);
    assert.ok(enigmi.has(x.id));
    assert.ok(!visti.slice(-30).includes(x.id));
    visti.push(x.id);
    a.orologio.ora+=3600000;
    assert.deepEqual(await leggi(),x);
  }
  a.orologio.ora=Date.parse('2027-03-28T22:00Z')-1;
  const prima=await leggi();
  a.orologio.ora++;
  assert.notEqual((await leggi()).id,prima.id);
});
