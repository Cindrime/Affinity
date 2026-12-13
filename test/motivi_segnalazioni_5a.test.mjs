import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('motivi in sette giorni, solo conteggi per admin',async()=>{
  const a = crea(), st = a.U.ctx.storage;
  const admin = await a.giocatore('capo',{admin:true}), g = await a.giocatore('ospite');
  const path = '/api/gestione/motivi-segnalazioni';
  for (const token of [undefined,g.token]) assert.equal((await a.chiama(path,{token})).status,403);
  assert.equal((await a.chiama('/api/acc/admin-motivi-segnalazioni',{token:g.token})).status,403);
  const settimana = 7*86400000;
  const righe = [[0,'spam'],[settimana,'insulti'],[1,'nickname'],[1,'testo riservato'],[0,''],[0,null],[settimana+1,'spam'],[-1,'spam']];
  for (const [i,[delta,s]] of righe.entries()) {
    const quando = new Date(a.orologio.ora-delta).toISOString();
    await st.put('bug:'+quando+'-'+i,{quando,nick:'privato',dove:s===null?'home':'segnalazione-giocatore',
      testo:'Segnalazione giocatore @spam'+(s?': '+s:'')});
  }
  const r = await a.chiama(path,{token:admin.token});
  assert.equal(r.status,200);
  assert.deepEqual(r.j,{motivi:{problemaApp:1,senzaMotivo:1,spam:1,nome:1,offese:1,altro:1}});
});
