import test from 'node:test';
import assert from 'node:assert/strict';
import {crea, storage} from './ambiente.mjs';
import {economiaAvvia, movimento, partitaEsito} from '../eco/utenti.js';
import {MONETE_MAX} from '../eco/config.js';
import {enigmi} from '../eco/percorsi.js';
import {cronologia} from '../eco/ledger.js';

const giorno = Date.parse('2026-12-10T12:00:00Z');
const ids = [...enigmi.keys()];
async function banco(risolti) {
  const cx = {st:storage(), ora:giorno, uid:'prova'};
  await cx.st.put({
    'cfg:eco':{scritture:true},
    'd:prova':{dati:{nativa:{monete:340, punti:1000, risolti}}},
  });
  return cx;
}
async function partita(cx, n, enigma, risolta = true) {
  const risposta = await partitaEsito(cx, {partita:'partita-' + n, enigma, risolta,
    tentativi:1, indizi:1, secondi:12});
  assert.equal(risposta.status, 200);
  return risposta.json();
}

test('120 partite, ripassi dopo la migrazione, sconfitte e ricevute ritrasmesse', async t => {
  const vecchi = ids.slice(0, 10);
  const cx = await banco(vecchi);
  await economiaAvvia(cx);
  const viste = new Set(vecchi);
  let vinte = 0, nuove = 0, monete = 0, xp = 0, ripassi = 0;
  for (let i=0; i<120; i++) {
    cx.ora = giorno + Math.floor(i / 20) * 86400000;
    const id = ids[i % 40], vinta = (i + Math.floor(i / 40)) % 4 !== 3;
    const prima = vinta && !viste.has(id);
    if (vinta) {
      vinte++;
      viste.add(id);
      if (prima) nuove++;
    }
    const r = await partita(cx, i, id, vinta);
    monete += r.monete;
    xp += r.xp;
    if (!prima) ripassi += r.monete;
    if (i % 5 === 0) {
      const bis = await partita(cx, i, id, vinta);
      assert.equal(bis.duplicato, true);
      assert.deepEqual(bis.saldo, r.saldo);
    }
    assert.equal(r.saldo.monete, 340 + monete);
    assert.equal(r.saldo.xp, 1000 + xp);
    if (!vinta) assert.deepEqual([r.monete, r.xp], [0, 0]);
  }
  t.diagnostic(JSON.stringify({vinte, nuove, monete, xp, ripassi}));
  assert.deepEqual({vinte, nuove, monete, xp, ripassi},
    {vinte:90, nuove:30, monete:960, xp:3000, ripassi:0});
  assert.equal((await cronologia(cx.st,cx.uid,200)).length,121);
});

test('Prima operazione già in partita, profilo grande e salvataggio prima della coda offline', async () => {
  const vecchi = Array.from({length:2600}, (_,i) => 'aehtra-' + (i + 1));
  const cx = await banco([...vecchi, null, {}, '', vecchi[0]]);
  const r = await partita(cx,1,vecchi[0]);
  assert.deepEqual([r.monete, r.xp], [0,0]);
  // Un nuovo salvataggio contiene la vittoria offline che la coda deve ancora accreditare.
  await cx.st.put('d:prova', {dati:{nativa:{risolti:[ids[0]]}}});
  const prima = await partita(cx,2,ids[0]);
  assert.deepEqual([prima.monete, prima.xp], [32,100]);
  for (const i of [1,1024,2048,2599]) {
    const bis = await partita(cx,i+100,vecchi[i]);
    assert.deepEqual([bis.monete, bis.xp], [0,0]);
  }
  const altro = await partita({...cx, uid:'altro'},1,vecchi[0]);
  assert.deepEqual([altro.monete,altro.xp], [32,100]);
});

test('I contatori giornalieri corrispondono agli accrediti, anche con una sola moneta di spazio', async t => {
  const cx = await banco([]);
  await economiaAvvia(cx);
  const satura = async () => cx.st.put('eco:prova',{...await cx.st.get('eco:prova'),monete:MONETE_MAX-1});
  await satura();
  const r = await partita(cx,1,ids[0]);
  assert.equal(r.monete,1);
  await satura();
  const bonus = await (await movimento(cx,{voce:'minigioco',chiave:'partita-minigioco-1',monete:60})).json();
  assert.equal(bonus.monete,1);
  const totale = await cx.st.get('vg:2026-12-10:prova');
  const gare = await cx.st.get('tpg:2026-12-10:prova');
  t.diagnostic(JSON.stringify({totale,gare}));
  assert.deepEqual([gare.monete,totale.tot,totale.minigioco.m], [1,1,1]);
  assert.deepEqual([gare.partite,totale.minigioco.n], [1,1]);
});

test('La cancellazione del profilo rimuove anche le soluzioni importate', async () => {
  const a = crea();
  const {id} = await a.giocatore('nome');
  const st = a.U.ctx.storage;
  await st.put('cfg:eco',{scritture:true});
  await st.put('d:'+id,{dati:{nativa:{risolti:[ids[0]]}}});
  await economiaAvvia({st,uid:id,ora:giorno});
  const prefix = 'mig:' + id + ':';
  assert.ok((await st.list({prefix})).size > 0);
  await a.U.cancellaAccount(id, await st.get('u:'+id));
  assert.equal((await st.list({prefix})).size,0);
});

test('Ricevuta persa al passaggio di livello, reinvio dopo altre partite e dopo mezzanotte', async () => {
  const cx = await banco([]);
  await cx.st.put('d:prova',{dati:{nativa:{monete:340,punti:1140}}});
  const prima = await partita(cx,1,ids[0]);
  assert.equal(prima.saldo.xp,1240);
  await partita(cx,2,ids[1],false);
  const ultima = await partita(cx,3,ids[2]);
  assert.equal(ultima.saldo.xp,1340);
  cx.ora += 86400000;
  for (const [indice, id, xp] of [[1,ids[0],100],[2,ids[1],0]]) {
    const bis = await partita(cx,indice,id);
    assert.equal(bis.duplicato,true);
    assert.deepEqual(bis.saldo,ultima.saldo);
    assert.deepEqual([bis.xpOriginali,bis.xpDopo],[xp,1240]);
    assert.equal(bis.xp,undefined);
    assert.equal(bis.monete,undefined);
  }
  assert.equal(await cx.st.get('tpg:2026-12-11:prova'),undefined);
  assert.equal((await cronologia(cx.st,cx.uid)).length,4);
  // Un codice già utilizzato per un altro enigma o una ricevuta assente
  // non possono far derivare un passaggio di livello dal saldo corrente.
  const collisione = await partita(cx,1,ids[3]);
  assert.equal(collisione.xpOriginali,undefined);
  await cx.st.delete('mv:prova:000000000002');
  const incompleta = await partita(cx,1,ids[0]);
  assert.deepEqual(incompleta,{ok:true, duplicato:true, saldo:ultima.saldo});
});
