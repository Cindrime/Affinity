import {test} from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

// Attraversiamo le rotte del server con profili sintetici senza stato badge6.
test('Party battaglia: la lettura ripetuta del risultato conta una sola partita', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const utenti = [];
  for (const nome of ['Orione','Cassiopea','Sirio']) utenti.push(await a.giocatore(nome));
  const [primo, secondo, terzo] = utenti;
  const codice = '12345';
  await st.put('sa:'+codice, {
    codice, modo:'battaglia', host:primo.id, t:Date.now(), inizio:Date.now()-5000,
    round:0, enigmi:await a.enigmi(1), esiti:[],
    giocatori:utenti.map(({id,nick})=>({id,nick,punti:0,visto:Date.now()})),
    mosse:[{[secondo.id]:{arreso:true,best:20},[terzo.id]:{arreso:true,best:10}}]
  });
  for (const rotta of ['stanza-mossa','stanza-stato']) {
    const r = await a.chiama('/api/acc/'+rotta,{token:primo.token,corpo:{codice,risolta:true,parola:(await a.R.ctx.storage.get('q:000000001')).parola}});
    assert.equal(r.status,200);
    assert.equal(r.j.stanza.finito,true);
    assert.equal(r.j.stanza.vince,primo.nick);
  }
  for (const {id} of utenti) {
    const c = await st.get('badge6:'+id);
    assert.equal(c.party,1);
    assert.equal(c.partyVinte,Number(id===primo.id));
  }
});

test('Weekend: due enigmi e due chiusure valgono una partecipazione e un podio', async t => {
  const fine = Date.parse('2026-12-13T23:00:00Z');
  t.mock.timers.enable({apis:['Date'],now:fine-60000});
  const a = crea(), st = a.U.ctx.storage;
  const {id,token} = await a.giocatore('Finalista');
  const weekend = '2026-12-12', enigmi = await a.enigmi(5);
  await st.put('tn:'+weekend,{membri:{},enigmi,weekendRivali:{}});
  for (const indice of [0,1]) {
    const q = await a.R.ctx.storage.get('q:'+String(indice+1).padStart(9,'0'));
    const r = await a.chiama('/api/acc/torneo-esito',{token,corpo:{
      weekend,indice,enigma:q.id,parola:q.parola,risolta:true,indizi:2,secondi:60,lingua:'it'
    }});
    assert.equal(r.status,200);
    assert.ok(r.j.mio.fatti.includes(indice));
  }
  assert.equal((await st.get('badge6:'+id)).tornei,1);
  t.mock.timers.setTime(fine);
  await a.U.chiudiTorneo();
  await a.U.chiudiTorneo();
  const c = await st.get('badge6:'+id);
  assert.deepEqual([c.tornei,c.podi,c.torneiVinti],[1,1,1]);
});

test('Detective: profilo vecchio, esiti incompleti e sincronizzazioni ripetute', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const {id,token} = await a.giocatore('Indagine');
  // La #399 controlla i casi approvati. Questa prova copre anche il formato precedente.
  await st.put('cfg:esito-detective:v1',{attivo:false});
  const salva = async nativa => {
    const r = await a.chiama('/api/acc/salva',{token,corpo:{dati:{nativa}}});
    assert.equal(r.status,200);
    return st.get('badge6:'+id);
  };
  const vecchio = (await st.get('d:'+id)).dati.nativa;
  const prima = await salva(vecchio);
  assert.equal(prima.chiusi ?? 0,0);
  assert.equal(prima.risolti ?? 0,0);
  const casiDetective = [{id:'caso-8',risolto:false},{id:'caso-9',risolto:true},
    {id:'caso-10'},null,{id:'caso-11',risolto:'false'}];
  for (const dati of [{...vecchio,casiDetective},{...vecchio,casiDetective},vecchio]) {
    const c = await salva(dati);
    assert.deepEqual([c.chiusi,c.risolti],[2,1]);
  }
  assert.deepEqual(await st.get('r:'+id) ?? [],[]);
});
