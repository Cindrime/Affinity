import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

const rotte = [
  ['parola-settimana', 'dal lingua parola'],
  ['modalita-settimana', 'dal lingua modalita testo'],
  ['enigma-consigliato', 'giorno id'],
  ['versione-minima', 'aggiorna minima obbligatoria testi'],
];

for (const [rotta, extra] of rotte) {
  test('Dati pubblici senza riferimenti al profilo · /api/' + rotta, async () => {
    const a = crea();
    a.orologio.ora = Date.parse('2026-12-13T10:00Z');
    const g = await a.giocatore('campione');
    const riservati = [g.id, g.token, 'campione@prova.it', a.env.AFFINITY_TOKEN];
    const st = a.U.ctx.storage;
    for (const attivo of [false, true]) {
      await st.put('cfg:' + rotta, {
        version: 1, attivo, minima: '2.0.0',
        autore: {uid: g.id, email: riservati[2], token: g.token},
      });
      for (const lingua of ['it', 'en', 'es', 'fr', 'de', 'pt-BR']) {
        const via = '/api/' + rotta + '?versione=1.0.0&lingua=' + lingua;
        const anonima = await a.chiama(via);
        const autenticata = await a.chiama(via, {token: g.token});
        for (const {status, j} of [anonima, autenticata]) {
          assert.equal(status, 200);
          assert.equal(j.attivo, attivo);
          const campi = attivo || rotta === 'versione-minima' ? extra.split(' ') : [];
          assert.deepEqual(Object.keys(j).sort(), ['attivo', 'version', ...campi].sort());
          const testo = JSON.stringify(j);
          assert.ok(!/"(?:email|uid|token|utenteId|password|idInterno|sessione)"\s*:/i.test(testo));
          for (const valore of riservati) assert.ok(!testo.includes(valore));
        }
        assert.deepEqual(anonima.j, autenticata.j);
        if (attivo && rotta.endsWith('-settimana')) assert.equal(anonima.j.lingua, lingua);
      }
    }
  });
}
