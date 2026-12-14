import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {leggi} from '../eco/ledger.js';
import {rapportoMonete} from '../eco/coerenza_monete_5a.js';
import {orariQualificazioni} from '../eco/qualificazioni.js';

test('Sfida, Daily, regalo, spesa e rimborso riconciliano entrambi i conti dopo ogni passaggio',async t=>{
  t.mock.method(globalThis,'fetch',async()=>{throw Error('Rete disattivata')});
  const a=crea(), st=a.U.ctx.storage;
  a.orologio.ora=Date.parse('2026-12-07T10:00Z');
  const primo=await a.giocatore('provauno',{monete:500,saldoServer:true});
  const altro=await a.giocatore('provadue',{monete:500,saldoServer:true});
  await st.put({'cfg:eco':{scritture:true},['am:'+primo.id]:[altro.id],['am:'+altro.id]:[primo.id]});
  async function verifica(previsto) {
    const saldi=await Promise.all([primo,altro].map(g=>leggi(st,g.id)));
    assert.deepEqual(saldi.map(s=>s.monete),[previsto,500]);
    const rapporto=await (await rapportoMonete(st)).json();
    assert.deepEqual(rapporto,{conti:2,differenze:[],dopo:null});
  }
  const invia=(rotta,corpo,g=primo)=>a.chiama('/api/acc/'+rotta,{token:g.token,corpo});
  async function ok(...args) {
    const r=await invia(...args);
    assert.equal(r.status,200,args[0]);
    return r.j;
  }
  await verifica(500);
  const [enigma]=await a.enigmi(1);
  const {parola}=await a.R.ctx.storage.get('q:000000001');
  const {sfida}=await ok('sfida-crea',{enigma,nick:altro.nick});
  const esito={id:sfida.id,risolta:true,parola,indizi:2,tentativi:3,secondi:20};
  await ok('sfida-esito',esito);
  await verifica(500);
  await ok('sfida-esito',{...esito,indizi:3,secondi:35},altro);
  await ok('sfida-esito',esito);
  await verifica(530);

  const daily=i=>ok('movimento',{voce:'daily-bonus',chiave:'daily-test-'+i});
  await Promise.all([daily(1),daily(1),daily(2)]);
  await verifica(570);
  const regalo=()=>a.U.regalo(primo.id,{chiave:'prova-premio-unico',monete:50});
  await Promise.all([regalo(),regalo()]);
  await verifica(620);
  const spesa=()=>ok('movimento',{voce:'spesa:aiuto-gettoni3',chiave:'prova-spesa',monete:75});
  await Promise.all([spesa(),spesa()]);
  await verifica(545);

  await a.riservaTornei(20);
  const [{fascia}]=orariQualificazioni(a.orologio.ora);
  const {id}=await ok('qualificazione-iscriviti',{fascia,quota:100});
  await verifica(445);
  await ok('torneo-esci',{id});
  await invia('torneo-esci',{id});
  await verifica(545);
});
