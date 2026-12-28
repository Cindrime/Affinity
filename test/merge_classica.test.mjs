import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {unisciTraguardi} from '../eco/progressi_uniti.js';

const giornoBonus = '2026-12-28';

for (const inverso of [false, true]) {
  test('Classica · record e soglie da due telefoni, ordine inverso ' + inverso, async () => {
    const a = crea();
    const g = await a.giocatore('aquila', {saldoServer:true, monete:150});
    const altro = await a.giocatore('vela', {saldoServer:true, monete:30});
    const salva = nativa => a.chiama('/api/acc/salva', {token:g.token, intestazioni:{'x-economia':'2'},
      corpo:{unisciProgressi:true, dati:{nativa}}});
    const leggi = async token => (await a.chiama('/api/acc/io', {token})).j.salvataggio.dati.nativa;
    const copie = [
      {aggiornato:100,monete:2,posseduti:['bundle:passato'],modi:{
        classica:{serie:10,record:18,giornoBonus,bonus:{5:25,10:25}}}},
      {aggiornato:200,monete:3,posseduti:['blu'],modi:{
        classica:{serie:1,record:15,giornoBonus,bonus:{10:25,15:25}},lampo:{record:95}}},
    ];
    if (inverso) copie.reverse();
    for (const copia of [...copie,...copie]) assert.equal((await salva(copia)).status,200);
    const n = await leggi(g.token);
    assert.deepEqual(n.modi.classica, {serie:1,record:18,giornoBonus,bonus:{5:25,10:25,15:25}});
    assert.deepEqual(n.modi.lampo,{record:95});
    assert.deepEqual(n.posseduti,['blu']);
    assert.equal(n.monete,150);
    assert.equal((await leggi(altro.token)).modi?.classica,undefined);
  });
}

test('Classica · archivio senza serie, riferimenti vecchi e dati malformati', () => {
  const n = {};
  unisciTraguardi(n,{modi:{classica:{serie:4,record:12,giornoBonus,bonus:{5:25}}}});
  assert.deepEqual(n.modi.classica,{record:12,giornoBonus,bonus:{5:25}});
  unisciTraguardi(n,{modi:{classica:{record:-8,giornoBonus:'2026-12-27',bonus:{10:25}}}});
  unisciTraguardi(n,{modi:{classica:{record:'19',giornoBonus,bonus:{0:7,10:-5,15:0,20:101,x:88}}}});
  assert.deepEqual(n.modi.classica,{record:12,giornoBonus,bonus:{5:25}});
  unisciTraguardi(n,{modi:{classica:{giornoBonus:'2026-12-29',bonus:{20:25}}}});
  assert.deepEqual(n.modi.classica,{record:12,giornoBonus:'2026-12-29',bonus:{20:25}});
});

test('Classica · bonus su due telefoni con chiavi di movimento diverse', async () => {
  const a = crea(), g = await a.giocatore('orione',{saldoServer:true,monete:100});
  await a.U.ctx.storage.put('cfg:eco',{scritture:true});
  const chiedi = i => a.chiama('/api/acc/movimento',{token:g.token,corpo:{
    voce:'classica-serie', rif:giornoBonus+'-5', chiave:'telefono-serie-'+i}});
  const r = await Promise.all([chiedi(1),chiedi(2)]);
  assert.deepEqual(r.map(x=>x.status),[200,200]);
  assert.deepEqual(r.map(x=>x.j.monete).sort((a,b)=>a-b),[0,25]);
  assert.equal((await a.U.ctx.storage.get('eco:'+g.id)).monete,125);
});
