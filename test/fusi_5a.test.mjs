import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {calendario} from '../eco/fasce_tornei.js';

const zone = ['Pacific/Honolulu','America/New_York','Europe/Rome','Asia/Kathmandu','Pacific/Kiritimati'];
function locale(ora,timeZone) {
  return new Intl.DateTimeFormat('en-GB',{timeZone,hourCycle:'h23',hour:'2-digit',minute:'2-digit'}).format(ora);
}
for (const [giorno,inizio,ore] of [
  ['2026-03-29',19,['08:50','14:50','20:50','00:35','08:50']],
  ['2026-10-25',20,['09:50','15:50','20:50','01:35','09:50']],
]) test('Cambio ora a Roma '+giorno, async t => {
  const gara = Date.parse(giorno+'T'+inizio+':00Z');
  const fine = gara + 3*3600000;
  t.mock.timers.enable({apis:['Date'],now:fine-1});
  const a = crea(), st = a.U.ctx.storage;
  await st.put('cfg:fasce:v1',{versione:1,attivo:true});
  for (const [i,zona] of zone.entries()) {
    const turno = zona==='America/New_York' ? Date.parse(giorno+'T00:00Z')+25*3600000 : gara;
    const leggi = ora => calendario(st,ora,zona);
    assert.equal(Date.parse((await leggi(turno-1)).at(-1).inizio),turno,zona);
    assert.equal((await leggi(turno)).length,0,zona);
    const avviso = locale(gara-600000,zona);
    assert.equal(avviso,ore[i]);
    assert.equal(avviso>='08:00' && avviso<'22:00',zona!=='Asia/Kathmandu');
  }
  for (const [ora,atteso] of [[fine-1,giorno],[fine,new Date(fine+7200000).toISOString().slice(0,10)]]) {
    t.mock.timers.setTime(ora);
    for(const zona of zone) {
      const r = await a.chiama('/api/daily/archivio',{intestazioni:{'x-timezone':zona}});
      assert.equal(r.j.oggi,atteso,zona);
    }
  }
});
