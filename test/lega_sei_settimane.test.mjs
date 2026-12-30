import { test } from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';
import { enigmi, inLingua } from '../eco/percorsi.js';
import { normalizza } from '../eco/config.js';

// 20 partite al giorno per profilo, con due ripassi. Il primo aprile cade
// di giovedì: il totale del mese riparte e quello della settimana continua.
test('Lega per sei settimane in sei lingue, con rinnovo sessione e cambio di mese', async t => {
  const inizio = Date.parse('2027-02-22T10:00:00Z');
  t.mock.timers.enable({ apis: ['Date'], now: inizio });
  const a = crea();
  a.orologio.ora = inizio;
  const profili = [];
  const bonus = { easy: 0, normal: 2, hard: 4, expert: 6, legendary: 8, mythic: 10, impossible: 12 };

  async function invia(g, via, corpo) {
    a.orologio.ora = Date.now();
    const { status, j } = await a.chiama('/api/acc/' + via, { token: g.token, corpo });
    assert.equal(status, 200, [via, g.lingua, new Date().toISOString()].join(' '));
    return j;
  }

  for (const lingua of ['it', 'en', 'fr', 'de', 'es', 'pt']) {
    const unici = new Map();
    for (const e of enigmi.values()) {
      const v = inLingua(e, lingua);
      if (v.indizi?.length !== 5 || (lingua !== 'it' && v.lingua !== lingua)) continue;
      unici.set(normalizza(v.parola).slice(0, 40), v);
    }
    assert.ok(unici.size >= 126, lingua);
    const g = await a.giocatore('lega' + lingua);
    profili.push({ ...g, lingua, enigmi: [...unici.values()], mese: 0, settimana: 0 });
  }

  for (let giorno = 0; giorno < 42; giorno++) {
    let ora = inizio + giorno * 86400000;
    t.mock.timers.setTime(ora);
    for (const [indice, g] of profili.entries()) {
      if (giorno === 28) {
        g.token = (await invia(g, 'entra', { chi: g.nick, password: 'password-lunga' })).token;
      }
      if (giorno % 7 === 0) g.settimana = 0;
      if (new Date().getUTCDate() === 1) g.mese = 0;
      for (let i = 0; i < 20; i++) {
        const ripasso = i >= 18, risolta = i < 13 || ripasso;
        const e = g.enigmi[(giorno % 7) * 18 + i % 18];
        const indizi = 1 + (i + indice) % 5;
        const r = await invia(g, 'lega-partita', {
          partita: 'partita-' + giorno + '-' + i, quando: new Date().toISOString(),
          modo: i === 0 ? 'daily' : 'classic', risolta, indizi, secondi: 15, tentativi: 3,
          lingua: g.lingua, elo: 1000, enigma: e.id, ...(risolta ? { parola: e.parola } : {}),
        });
        // Calcolo atteso indipendente dal codice di produzione.
        const punti = ripasso ? 0 : !risolta ? 2 :
          [60, 50, 40, 30, 20][indizi - 1] + 5 + bonus[enigmi.get(e.id).difficolta] + (i === 0 ? 20 : 0);
        const caso = [g.lingua, giorno, i, e.id].join(' ');
        assert.equal(r.guadagno, punti, caso);
        assert.equal(r.contata, !ripasso, caso);
        g.settimana += punti;
        g.mese += punti;
        if (!ripasso) assert.equal(r.punti, g.settimana, caso);
        ora += 20000;
        t.mock.timers.setTime(ora);
      }
    }
    for (const g of profili) {
      const sett = await invia(g, 'classifica', { tipo: 'settimana' });
      const mese = await invia(g, 'classifica', { tipo: 'mese' });
      const io = (await invia(g, 'lega', {})).membri.find(x => x.io);
      assert.equal(io?.partite, 18 * (giorno % 7 + 1));
      assert.equal(io?.punti, g.settimana);
      assert.equal(sett.mia?.valore, g.settimana);
      assert.equal(mese.mia?.valore, g.mese);
      assert.equal(sett.classifica.find(x => x.io)?.pos, sett.mia.pos);
    }
  }
});
