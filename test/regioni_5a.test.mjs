import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {FasceGiocatori} from '../eco/regioni_5a.js';

test('10.000 profili con fuso dichiarato, ordine invariato',()=>{
  const f=new FasceGiocatori();
  const v=Array.from({length:10000},(_,i)=>{
    f.dichiara(i,['Europe/Rome','America/Sao_Paulo','Asia/Tokyo','Pacific/Auckland'][i%4]);
    return [i,10000-i];
  });
  assert.equal(f.seleziona(0,v).valori.length,2500);
  assert.equal(f.seleziona(1,v).valori.length,2500);
  assert.equal(f.seleziona(2,v).valori.length,5000);
  assert.deepEqual(f.seleziona(3,v).valori[0],[2,9998]);
});
test('Senza fuso resta globale, cambio immediato e disattivazione',async()=>{
  const a=crea(), st=a.U.ctx.storage, uno=await a.giocatore('Roma'),due=await a.giocatore('Lima');
  await st.put('el:'+uno.id,990);
  await st.put('el:'+due.id,1000);
  const lista=async(g,fuso)=>(await a.chiama('/api/acc/classifica',{token:g.token,corpo:{ambito:'regione',fuso}})).j;
  assert.equal((await lista(uno)).ambito,'tutti');
  await lista(due,'America/Lima');
  assert.equal((await lista(uno,'Europe/Rome')).totale,1);
  assert.equal((await lista(uno,'America/Chicago')).mia.pos,2);
  assert.equal((await lista(uno,'America/Finto')).ambito,'tutti');
  await st.put('cfg:regioni:v1',{attivo:false});
  assert.equal((await lista(uno,'Europe/Rome')).ambito,'tutti');
});
