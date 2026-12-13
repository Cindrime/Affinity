// Diagnosi locale. Stampa il confronto senza cambiare regole o saldi reali.
// node --import ./test/registra.mjs tool/cambio_ora_6b.mjs
import {crea} from '../test/ambiente.mjs';
import {PREMI_ACCESSO} from '../eco/config.js';
import assert from 'node:assert/strict';

for(const giorni of [
  ['2026-03-29T12:00+02:00','2026-03-30T00:15+02:00'],
  ['2026-10-24T12:00+02:00','2026-10-25T23:15+01:00']
]){
  const a=crea();
  a.orologio.ora=Date.parse(giorni[0]);
  const capo=await a.giocatore('capo',{admin:true});
  const g=await a.giocatore('demo');
  const post=async(path,token,corpo)=>{
    const r=await a.chiama('/api/'+path,{token,corpo});
    assert.equal(r.status,200);
    return r.j;
  };
  await post('gestione/economia',capo.token,{scritture:true,conferma:'ATTIVA',nota:'prova'});
  await post('gestione/pubblicita',capo.token,{guadagni:true});
  await post('acc/economia-avvia',g.token,{});
  for(const [i,t] of giorni.entries()){
    a.orologio.ora=Date.parse(t);
    const r=await post('acc/movimento',g.token,{voce:'accesso',chiave:'accesso-6b-'+i});
    console.log(t,'atteso',PREMI_ACCESSO[i],'ricevuto',r.monete,
      r.monete===PREMI_ACCESSO[i]?'OK':'DIFFERENZA');
  }
}
