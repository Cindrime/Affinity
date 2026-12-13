import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {scegli} from '../eco/sfide_giorno_5a.js';

test('60 sfide distinte in ogni lingua con prima lettera fissa',()=>{
  for (const lingua of ['it','en','fr','es','de','pt-BR']) {
    const parole = new Set();
    for(let n=0;n<60;n++) {
      const ora = Date.UTC(2026,0,1+n,12);
      const {soluzione,sfida} = scegli(ora,lingua);
      assert.deepEqual(scegli(ora+3600000,lingua).sfida,sfida);
      assert.equal(sfida.lingua,lingua);
      assert.notEqual(sfida.lettere,soluzione);
      assert.equal(sfida.lettere[0],soluzione[0]);
      assert.deepEqual([...sfida.lettere].sort(),[...soluzione].sort());
      parole.add(soluzione);
    }
    assert.equal(parole.size,60);
  }
});

test('premio unico anche in parallelo e cambio alla mezzanotte romana',async()=>{
  const a=crea(), st=a.U.ctx.storage, path='/api/acc/sfida-giorno';
  a.orologio.ora=Date.parse('2026-07-01T21:59:59Z');
  const {token,id}=await a.giocatore('Anagramma',{monete:100});
  await st.put('cfg:eco',{scritture:true});
  const get=()=>a.chiama(path,{token});
  const {j}=await get();
  assert.equal(j.giorno,'2026-07-01');
  assert.equal(j.soluzione,undefined);
  const invia=(lingua,risposta)=>a.chiama(path,{token,corpo:{giorno:j.giorno,lingua,risposta}});
  assert.equal((await invia('it','?')).j.corretta,false);
  const esiti=await Promise.all(['it','en'].map(l=>invia(l,scegli(a.orologio.ora,l).soluzione)));
  assert.deepEqual(esiti.map(r=>r.j.monete).sort((a,b)=>a-b),[0,10]);
  assert.equal((await st.get('eco:'+id)).monete,110);
  assert.equal((await get()).j.ritirato,true);
  a.orologio.ora+=1000;
  assert.equal((await get()).j.giorno,'2026-07-02');
  assert.equal((await invia('it','?')).status,409);
  await st.put('cfg:sfida-giorno:v1',{attivo:false});
  assert.equal((await get()).status,404);
});
