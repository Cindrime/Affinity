import { test } from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';
import { assegnaPremiDailyMensili } from '../eco/premi_daily.js';

test('Daily: due richieste concorrenti sbloccano un solo premio', async () => {
  const a = crea(), giorno = '2026-12-12', account = 'viola';
  const invia = () => assegnaPremiDailyMensili(a.U.ctx.storage, {
    attivo:true, account, giorno, esiti:[{account,giorno,risolta:true,sospetto:''}],
    catalogo:{versione:1,obiettivi:[{id:'prova-daily',regola:'daily_mese',soglia:1,monete:0}]}
  });
  assert.equal((await Promise.all([invia(),invia()])).flat().length,1);
});

for (const scritture of [false,true]) test('Regalo con chiave stabile, scritture '+scritture, async () => {
  const a = crea(), st = a.U.ctx.storage;
  const {id} = await a.giocatore('Viola',{monete:10,saldoServer:true});
  await st.put('cfg:eco',{scritture});
  const saldo = async () => (await st.get('eco:'+id)).monete;
  const prima = await saldo();
  const invia = () => a.U.regalo(id,{chiave:'weekend:2026-12-12:'+id,oggetto:'coppa_torneo',monete:50});
  await invia();
  await invia();
  assert.equal((await st.get('r:'+id)).length,1);
  await st.delete('r:'+id);
  await invia();
  assert.equal((await st.get('r:'+id))?.length ?? 0,0);
  assert.equal(await saldo(),prima+(scritture?50:0));
  await Promise.all([1,2].map(() => a.U.regalo(id,{monete:1})));
  assert.equal((await st.get('r:'+id)).length,2);
});

test('Torneo: doppia chiusura del weekend, una coppa', async t => {
  const a = crea(), st = a.U.ctx.storage;
  const {id} = await a.giocatore('Viola');
  t.mock.timers.enable({apis:['Date'],now:Date.parse('2026-12-13T23:00:00Z')});
  await st.put('tn:2026-12-12',{membri:{[id]:{p:50,fatti:[0]}}});
  await Promise.all([a.U.chiudiTorneo(),a.U.chiudiTorneo()]);
  assert.deepEqual((await st.get('r:'+id)).map(r => r.oggetto),['coppa_torneo']);
});
