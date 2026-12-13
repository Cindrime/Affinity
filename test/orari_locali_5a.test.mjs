import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('GET tornei mantiene UTC e converte il giorno locale anche oltre mezzanotte', async () => {
  const a = crea();
  let token;
  const lista = async fuso => {
    const r = await a.chiama('/api/acc/tornei?fuso='+encodeURIComponent(fuso),{token});
    assert.equal(r.status,200);
    return r.j.circuito_annuale.qualifica.fasce;
  };
  a.orologio.ora = Date.parse('2026-01-05T12:00Z');
  ({token} = await a.giocatore('Calendario'));
  for (const [zona,locale] of Object.entries({
    'Pacific/Honolulu':'2026-01-07 10:00','America/Sao_Paulo':'2026-01-07 17:00',
    'Europe/Rome':'2026-01-07 21:00','Pacific/Kiritimati':'2026-01-08 10:00'
  })) {
    const [f] = await lista(zona);
    assert.equal(f.inizio,'2026-01-07T20:00:00.000Z');
    assert.equal(f.inizioLocale,locale);
  }
  a.orologio.ora = Date.parse('2026-03-02T12:00Z');
  ({token} = await a.giocatore('Primavera'));
  const fasce = await lista('America/New_York');
  assert.equal(fasce[0].inizioLocale,'2026-03-04 15:00');
  assert.equal(fasce.at(-1).inizioLocale,'2026-03-08 16:00');
  assert.equal((await lista('Area/Fittizia'))[0].inizioLocale,undefined);
  await a.U.ctx.storage.put('cfg:orari-locali:v1',{attivo:false});
  assert.equal((await lista('Europe/Rome'))[0].inizioLocale,undefined);
});
