import test from 'node:test';
import assert from 'node:assert/strict';
import {orariQualificazioni} from '../eco/qualificazioni.js';
import {statoFascia} from '../eco/stati_fasce.js';

// Domenica alle 21 a Roma. In Giappone e Nuova Zelanda è già lunedì.
// USA, Italia e Nuova Zelanda cambiano ora in settimane diverse.
const zone = ['America/New_York','America/Los_Angeles','America/Sao_Paulo','Asia/Tokyo','Pacific/Auckland'];
const casi = [
  ['03-01',20,15,12,17,5,9],
  ['03-08',20,16,13,17,5,9],
  ['03-29',19,15,12,16,4,8],
  ['04-05',19,15,12,16,4,7],
  ['09-27',19,15,12,16,4,8],
  ['10-25',20,16,13,17,5,9],
  ['11-01',20,15,12,17,5,9],
];

function locale(istante,timeZone) {
  const formato = new Intl.DateTimeFormat('en-GB',{timeZone,weekday:'short',hour:'2-digit',minute:'2-digit',hourCycle:'h23'});
  const parti = Object.fromEntries(formato.formatToParts(istante).map(p=>[p.type,p.value]));
  return [parti.weekday,Number(parti.hour),Number(parti.minute)];
}

for (const [data,utc,...ore] of casi) {
  test('Fascia domenicale e cambio ora del 2026-'+data,()=>{
    const atteso = Date.parse('2026-'+data+'T'+utc+':00:00Z');
    const prima = atteso-60001;
    const [fascia,...altre] = orariQualificazioni(prima);
    assert.deepEqual(altre,[]);
    assert.equal(Date.parse(fascia.inizio),atteso);
    assert.deepEqual(locale(atteso,'Europe/Rome'),['Sun',21,0]);
    for (const [i,zona] of zone.entries()) {
      assert.deepEqual(locale(Date.parse(fascia.inizio),zona),[i<3?'Sun':'Mon',ore[i],0],zona);
    }
    assert.match(statoFascia(fascia.inizio,prima,'en-US'),/2 min$/);
    assert.match(statoFascia(fascia.inizio,atteso-60000,'pt-BR'),/1 min/);
    assert.equal(statoFascia(fascia.inizio,atteso,'en-US'),'Registration closed');
    assert.equal(statoFascia(fascia.inizio,prima,'en-US',true),'Registration closed');
    assert.deepEqual(orariQualificazioni(atteso),[]);
  });
}

test('La settimana conserva le quattro ore di Roma attraverso i due cambi',()=>{
  for (const lunedi of ['2026-03-23','2026-10-19']) {
    const fasce = orariQualificazioni(Date.parse(lunedi+'T00:00:00Z'));
    assert.deepEqual(fasce.map(f=>locale(Date.parse(f.inizio),'Europe/Rome')),
      [['Wed',21,0],['Fri',21,0],['Sat',16,0],['Sun',21,0]]);
    assert.ok(fasce.every(f=>f.settimana===lunedi));
  }
});
