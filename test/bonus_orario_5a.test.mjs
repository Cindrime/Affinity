import test from 'node:test';
import assert from 'node:assert/strict';
import {fattore} from '../eco/bonus_orario_5a.js';
import {INTERRUTTORI} from '../eco/interruttori.js';
import {crea} from './ambiente.mjs';
import worker from '../eco/worker_avventure.js';
const dati = {version:1,inizio:'2026-12-05T10:00:00Z',fine:'2026-12-06T10:00:00Z',moltiplicatore:3};
const da = Date.parse(dati.inizio), a = Date.parse(dati.fine);
test('inizio incluso, fine esclusa e configurazioni non valide', () => {
  const c = {...dati,attivo:true};
  for (const [t,n] of [[da-1,1],[da,3],[da+1,3],[a-1,3],[a,1],[a+1,1]]) assert.equal(fattore(c,t),n);
  for (const err of [{version:0},{attivo:false},{inizio:'2026-02-30T00:00:00Z'},{moltiplicatore:8},{fine:c.inizio}])
    assert.equal(fattore({...c,...err},da),1);
});

test('solo admin, spento di base, nessun cumulo, nessun doppio credito, tetto invariato', async () => {
  const app = crea(), st = app.U.ctx.storage;
  const voce = INTERRUTTORI.find(v => v.id === 'bonus-orario');
  assert.equal(voce.predefinito,false);
  const origin = 'https://affinity.test', url = origin+'/api/admin/bonus-orario?k='+app.env.AFFINITY_TOKEN;
  const salva = (c,o=origin) => worker.fetch(new Request(url,{method:'POST',headers:{origin:o},
    body:new URLSearchParams({regole:JSON.stringify(c)})}),app.env,{});
  assert.equal((await app.chiama('/api/admin/bonus-orario')).status,403);
  assert.equal((await salva(dati,'https://altro.test')).status,403);
  assert.equal((await salva({...dati,attivo:true})).status,400);
  assert.equal((await salva(dati)).status,303);
  const admin = await app.giocatore('capo',{admin:true});
  const g = await app.giocatore('tester',{monete:0,punti:0});
  assert.equal((await app.chiama('/api/gestione/economia',{token:admin.token,corpo:{scritture:true,conferma:'ATTIVA',nota:'test'}})).status,200);
  const gioca = async i => (await app.chiama('/api/acc/partita-esito',{token:g.token,corpo:{
    partita:'prova-'+i,enigma:'enigma-'+i,tentativi:1,indizi:1,secondi:30,risolta:true}})).j;
  app.orologio.ora = da;
  assert.equal((await gioca(1)).monete,32);
  await st.put(voce.chiave,{...dati,[voce.campo]:true});
  await app.R.ctx.storage.put('evento',{tipo:'monete',molt:2,fino:dati.fine,titolo:'Doppie'});
  const p = await gioca(2);
  assert.equal(p.monete,96);
  assert.equal(p.xp,100);
  assert.equal((await gioca(2)).duplicato,true);
  for(let i=3;i<=6;i++) assert.equal((await gioca(i)).monete,96);
  assert.equal((await gioca(7)).monete,88);
  assert.equal((await gioca(8)).monete,0);
});

test('Classica applica il bonus una volta a entrambi i giocatori', async () => {
  const app = crea(), st = app.U.ctx.storage;
  const x = await app.giocatore('primo',{monete:0}), y = await app.giocatore('secondo',{monete:0});
  await st.put('cfg:eco',{scritture:true});
  await st.put('bonus-orario:v1',{...dati,attivo:true});
  const d = {a:{id:x.id},b:{id:y.id},codice:'abc123',t:da,classica:true};
  await app.U.premiaDuello(d,x.id,'');
  await app.U.premiaDuello(d,x.id,'');
  assert.equal((await st.get('tpg:2026-12-05:'+x.id)).monete,105);
  assert.equal((await st.get('tpg:2026-12-05:'+y.id)).monete,60);
});
