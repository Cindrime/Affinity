import test from 'node:test';
import assert from 'node:assert/strict';

// Oracolo per la verifica manuale del promemoria. Non esegue il plugin Flutter.
function ora(istante, timeZone) {
  return new Intl.DateTimeFormat('it-IT',{timeZone,hourCycle:'h23',hour:'2-digit',minute:'2-digit'})
    .format(new Date(istante));
}
function ammesso(hhmm) {
  return hhmm >= '08:00' && hhmm < '22:00';
}

test('Torneo · estremi locali della fascia concordata',()=>{
  assert.deepEqual(['07:59','08:00','21:59','22:00'].map(ammesso),[false,true,true,false]);
});
test('Torneo · la stessa ora italiana cambia esito a Istanbul con l’ora legale',()=>{
  for (const [utc,istanbul,tokyo,newYork,attivo] of [
    ['2026-03-28T19:50Z','22:50','04:50','15:50',false],
    ['2026-03-29T18:50Z','21:50','03:50','14:50',true],
    ['2026-10-24T18:50Z','21:50','03:50','14:50',true],
    ['2026-10-25T19:50Z','22:50','04:50','15:50',false]
  ]) {
    const locali = ['Europe/Rome','Europe/Istanbul','Asia/Tokyo','America/New_York'].map(z=>ora(utc,z));
    assert.deepEqual(locali,['20:50',istanbul,tokyo,newYork],utc);
    assert.deepEqual(locali.map(ammesso),[true,attivo,false,true],utc);
  }
});
