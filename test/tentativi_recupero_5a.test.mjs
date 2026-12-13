import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Attesa crescente e limite orario per account anche cambiando codice',async t=>{
  const a=crea(), st=a.U.ctx.storage, inizio=Date.now();
  t.mock.timers.enable({apis:['Date'],now:inizio});
  const {id}=await a.giocatore('luna');
  await a.giocatore('sole');
  const codice=nick=>st.put('rc:'+nick+'@prova.it',{t:Date.now(),n:0,h:'prova'});
  const prova=async (ms,nick='luna')=>{
    t.mock.timers.setTime(inizio+ms);
    return (await a.chiama('/api/acc/reimposta',{corpo:{email:nick+'@prova.it',codice:'errato'}})).status;
  };
  await codice('luna');
  await codice('sole');
  assert.equal(await prova(0),400);
  assert.equal(await prova(0),400);
  assert.equal(await st.get('tentativi-recupero:'+id),undefined);
  await st.put('cfg:tentativi-recupero',{version:1,attivo:true,massimo:3,secondi:1});
  assert.deepEqual(await Promise.all([prova(0),prova(0)]).then(x=>x.sort()),[400,429]);
  assert.equal(await prova(999),429);
  assert.equal(await prova(1000),400);
  await codice('luna');
  assert.equal(await prova(2999),429);
  assert.equal(await prova(3000),400);
  assert.equal(await prova(7000),429);
  assert.equal(await prova(7000,'sole'),400);
  assert.equal(await prova(3599999),429);
  await codice('luna');
  assert.equal(await prova(3600000),400);
});
