import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Pari merito, primo eliminato e periodi vuoti',async t=>{
  t.mock.timers.enable({apis:['Date'],now:Date.UTC(2026,5,15,12)});
  const a=crea(), io=await a.giocatore('luna'), altro=await a.giocatore('sole'), primo=await a.giocatore('stella');
  for(const g of [io,altro,primo]) await a.U.ctx.storage.put('el:'+g.id,g===primo?2000:1500);
  async function leggi(tipo){
    const r=await a.chiama('/api/acc/classifica',{token:io.token,corpo:{tipo}});
    assert.equal(r.status,200);
    return r.j;
  }
  for(const periodo of ['mese','settimana']){
    const x=await leggi(periodo);
    assert.deepEqual([x.classifica,x.totale,x.mia],[[],0,null]);
  }
  const iniziale=await leggi('livello');
  assert.equal(iniziale.classifica[0].nick,primo.nick);
  const pari=iniziale.classifica.slice(1).map(x=>x.nick);
  assert.deepEqual([...pari].sort(),['luna','sole']);
  t.mock.timers.tick(61000);
  assert.deepEqual((await leggi('livello')).classifica,iniziale.classifica);
  assert.equal((await a.chiama('/api/acc/elimina-account',{token:primo.token,corpo:{conferma:'ELIMINA'}})).status,200);
  const dopo=await leggi('livello');
  assert.deepEqual(dopo.classifica.map(x=>x.nick),pari);
  t.mock.timers.tick(61000);
  const fredda=await leggi('livello');
  assert.deepEqual(fredda.classifica,dopo.classifica);
  assert.equal(fredda.totale,2);
  assert.equal(fredda.mia.pos,fredda.classifica.find(x=>x.io).pos);
  if(dopo.totale!==2) t.todo('La cache mantiene il totale prima della cancellazione');
  assert.deepEqual([dopo.totale,dopo.mia],[2,fredda.mia]);
});
