import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {avanza} from '../eco/utenti.js';

async function prepara() {
  const a=crea(), st=a.U.ctx.storage;
  await st.put('cfg:eco',{scritture:true});
  await a.riservaTornei(60);
  const {token}=await a.giocatore('Capoturno',{monete:1000});
  const api=async(nome,corpo,t=token)=>(await a.chiama('/api/acc/torneo-'+nome,{token:t,corpo})).j;
  const p=await api('preventivo',{formato:'punteggio',visibilita:'pubblico',capienza:8});
  const {torneo}=await api('crea',{preventivo:p.nonce});
  const id=torneo.id;
  return {a,st,id,api,leggi:()=>st.get('tr:'+id)};
}
for (const attivo of [true,false]) test('Posti esauriti e doppio invio, avvio immediato '+attivo,async()=>{
  const {a,st,id,api,leggi}=await prepara();
  if(!attivo) await st.put('cfg:torneo-pieno:v1',{attivo:false});
  for(let i=0;i<8;i++) {
    const {token}=await a.giocatore('Posto'+i,{monete:500});
    const p=await api('preventivo-iscrizione',{id},token);
    const invia=()=>api('unisciti',{id,preventivo:p.nonce},token);
    await invia();
    if(i===0) await invia();
    assert.equal((await leggi()).iscritti.length,i+1);
  }
  const t=await leggi();
  assert.equal(t.stato,attivo?'in_corso':'iscrizioni');
  if(!attivo) {
    await avanza({st,ora:Date.parse(t.iscrizioniFino)},id);
    assert.equal((await leggi()).stato,'in_corso');
  }
});
test('Scadenza senza giocatori',async()=>{
  const {st,id,leggi}=await prepara();
  await avanza({st,ora:Date.parse((await leggi()).iscrizioniFino)},id);
  assert.equal((await leggi()).stato,'annullato');
});
