import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('La Ruota recupera il premio dello stesso profilo senza ripetere il giro', async () => {
  const a = crea();
  const admin = await a.giocatore('admin1', {admin:true});
  const g = await a.giocatore('alma', {monete:100});
  const altro = await a.giocatore('bruno', {monete:100});
  const attiva = await a.chiama('/api/gestione/economia', { token:admin.token, corpo:{scritture:true, conferma:'ATTIVA', nota:'prova'} });
  assert.equal(attiva.status, 200);
  const ruota = (utente, corpo) => a.chiama('/api/acc/ruota-gira', {token:utente.token, corpo});
  const verifica = {verificaChiave:'giro-0001'};
  const tardi = {verificaChiave:'giro-tardi'};
  assert.deepEqual((await ruota(g, tardi)).j, {assente:true});
  assert.equal((await ruota(g, {chiave:'giro-tardi'})).status,409);
  assert.deepEqual((await ruota(g, tardi)).j, {assente:true});
  const inizio = await ruota(g, {chiave:'giro-0001', gratis:false});
  assert.equal(inizio.status, 200);
  assert.deepEqual((await ruota(altro, verifica)).j, {assente:true});
  for (let i=0; i<2; i++) {
    const r = await ruota(g, verifica);
    assert.deepEqual(r.j, {...inizio.j, duplicato:true});
  }
  assert.equal((await ruota(g, {verificaChiave:'', chiave:'giro-0002'})).status,400);
  const saldo = (await a.chiama('/api/acc/economia', {token:g.token})).j;
  assert.equal(saldo.saldo.monete, 50 + inizio.j.monete);
  assert.equal(saldo.cronologia.filter(x => x.tipo==='spesa:ruota').length,1);
  assert.equal((await ruota(g, {chiave:'giro-0002', gratis:true})).status, 200);
});
