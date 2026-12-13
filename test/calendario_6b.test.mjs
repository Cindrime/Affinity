import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

for (const [nome,orari,premi] of [
  ['mezzanotte e cambio di fuso sul telefono',['2026-03-20T22:59Z','2026-03-20T19:00-04:00','2026-03-21T08:00+09:00'],[10,15,0]],
  ['giorno saltato',['2026-03-20T12:00Z','2026-03-22T12:00Z'],[10,10]],
  ['ora legale',['2026-03-28T12:00Z','2026-03-29T12:00Z'],[10,15]],
  ['ora ripetuta',['2026-10-25T02:30+02:00','2026-10-25T02:30+01:00'],[10,0]],
]){
  test('Premio di accesso · '+nome,async()=>{
    const a=crea(); a.orologio.ora=Date.parse(orari[0]);
    const capo=await a.giocatore('capo',{admin:true}),g=await a.giocatore('provaserie');
    await a.chiama('/api/gestione/economia',{token:capo.token,corpo:{scritture:true,conferma:'ATTIVA',nota:'prova'}});
    await a.chiama('/api/gestione/pubblicita',{token:capo.token,corpo:{guadagni:true}});
    await a.chiama('/api/acc/economia-avvia',{token:g.token});
    for(const [i,ora] of orari.entries()){
      a.orologio.ora=Date.parse(ora);
      const r=await a.chiama('/api/acc/movimento',{token:g.token,corpo:{voce:'accesso',chiave:'accesso-6b-'+i}});
      assert.equal(r.status,200,JSON.stringify(r.j));
      assert.equal(r.j.monete,premi[i]);
    }
  });
}

test('Calendario · il giorno civile può durare 23 o 25 ore',()=>{
  const data=ms=>new Intl.DateTimeFormat('sv-SE',{timeZone:'Europe/Rome'}).format(ms);
  for(const [prima,dopo,ore] of [
    ['2026-03-29T00:00+01:00','2026-03-30T00:00+02:00',23],
    ['2026-10-25T00:00+02:00','2026-10-26T00:00+01:00',25]
  ]){
    assert.notEqual(data(Date.parse(prima)),data(Date.parse(dopo)));
    assert.equal((Date.parse(dopo)-Date.parse(prima))/3600000,ore);
  }
});
