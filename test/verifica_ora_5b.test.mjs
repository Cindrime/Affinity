import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

for (const [mese, primo, secondo, terzo] of [
  ['marzo', '2026-03-29T12:00+02:00', '2026-03-30T00:15+02:00', '2026-03-31T00:00+02:00'],
  ['ottobre', '2026-10-24T12:00+02:00', '2026-10-25T23:15+01:00', '2026-10-26T00:00+01:00']
]) {
  test('Accessi di '+mese+' · un secondo invio non interrompe la serie di tre giorni', async () => {
    const a=crea();
    a.orologio.ora=Date.parse(primo);
    const admin=await a.giocatore('gestore',{admin:true});
    const g=await a.giocatore('esempio');
    const config=await a.chiama('/api/gestione/economia',{
      token:admin.token,corpo:{scritture:true,conferma:'ATTIVA',nota:'prova locale'}
    });
    assert.equal(config.status,200);
    await a.chiama('/api/acc/economia-avvia',{token:g.token});
    for (const [i,ora] of [primo,secondo,secondo,terzo].entries()) {
      a.orologio.ora=Date.parse(ora);
      // Chiavi diverse per provare il limite giornaliero anche da una seconda richiesta.
      const r=await a.chiama('/api/acc/movimento',{
        token:g.token,corpo:{voce:'accesso',chiave:'verifica-ora-'+i}
      });
      assert.equal(r.status,200);
      assert.equal(r.j.monete,[10,15,0,20][i],ora);
    }
  });
}
