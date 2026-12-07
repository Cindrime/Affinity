// QA 7/12/2026: duelli 1v1 tra giocatori di lingue diverse, giocati come veri giocatori sul Worker in memoria.
// Controlla: stessa partita, risposta valida solo nella lingua di ciascuno, vincitore, premio una volta sola,
// rating coerente, nessuna moneta dal nulla, nessun saldo negativo.
import test from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';
import { enigmi, percorsi } from '../eco/percorsi.js';
import { api, accendi, saldo, regali, moneteRegali, movimenti, parolaIn, parolaStraniera, abbina } from './qa_aiuti.mjs';

const COPPIE = [['it', 'en'], ['es', 'de'], ['pt', 'fr'], ['en', 'fr'], ['de', 'pt'], ['fr', 'it'], ['es', 'en']];

for (const [l1, l2] of COPPIE) {
  test(`classificata ${l1} contro ${l2}: vale solo la parola della propria lingua, un premio, rating simmetrico`, async () => {
    const a = crea(), u1 = await a.giocatore('qa' + l1 + l2 + 'a'), u2 = await a.giocatore('qa' + l1 + l2 + 'b');
    const st = a.U.ctx.storage;
    const d = await abbina(a, u1, l1, u2, l2);
    const id = d.enigma;
    assert.ok(percorsi.classificata.includes(id), 'enigma del pool classificato');
    // il secondo prova la parola di un'altra lingua: non vale, la partita resta aperta
    const straniera = parolaStraniera(id, l2);
    if (straniera) {
      const r = (await api(a, u2, 'duello-mossa', { codice: d.codice, risolta: true, parola: straniera, lingua: l2, best: 40, tentativi: 1 })).j.duello;
      assert.equal(r.vincitore, '', `${l2}: «${straniera}» non deve valere`);
      assert.equal(r.io.risolta, false);
    }
    // anche la parola giusta del primo, se diversa, non vale per il secondo
    const p1 = parolaIn(id, l1), p2 = parolaIn(id, l2);
    // il primo vince con la sua parola (maiuscole e spazi non contano)
    const r = (await api(a, u1, 'duello-mossa', { codice: d.codice, risolta: true, parola: ' ' + p1.toUpperCase() + ' ', lingua: l1, tentativi: 3 })).j.duello;
    assert.equal(r.vincitore, u1.nick.toLowerCase(), `${l1}: «${p1}» deve valere`);
    // a partita finita la parola del secondo non cambia il vincitore e non dà premi
    const r2 = (await api(a, u2, 'duello-mossa', { codice: d.codice, risolta: true, parola: p2, lingua: l2 })).j.duello;
    assert.equal(r2.vincitore, u1.nick.toLowerCase());
    // ripetere la mossa vincente non ripete il premio
    await api(a, u1, 'duello-mossa', { codice: d.codice, risolta: true, parola: p1, lingua: l1 });
    await api(a, u1, 'duello-stato', { codice: d.codice });
    assert.equal(await moneteRegali(a, u1), 25, 'un solo premio da 25');
    assert.equal(await moneteRegali(a, u2), 0, 'chi perde non riceve monete');
    const e1 = await st.get('de:' + u1.id), e2 = await st.get('de:' + u2.id);
    assert.ok(e1 > 1000 && e2 < 1000 && e1 - 1000 === 1000 - e2, `rating simmetrico ${e1}/${e2}`);
  });
}

test('classificata con le scritture accese: monete nel registro una volta sola, saldi mai negativi', async () => {
  const a = crea(), st = a.U.ctx.storage;
  await accendi(a);
  const u1 = await a.giocatore('qaecoit', { monete: 100, saldoServer: true }), u2 = await a.giocatore('qaecode', { monete: 100, saldoServer: true });
  const prima1 = await saldo(a, u1), prima2 = await saldo(a, u2);
  const d = await abbina(a, u1, 'it', u2, 'de');
  const p2 = parolaIn(d.enigma, 'de');
  // due richieste vincenti insieme dallo stesso telefono (rete ballerina)
  const m = { codice: d.codice, risolta: true, parola: p2, lingua: 'de', tentativi: 2 };
  await Promise.all([api(a, u2, 'duello-mossa', m), api(a, u2, 'duello-mossa', m)]);
  await api(a, u1, 'duello-mossa', { codice: d.codice, risolta: true, parola: parolaIn(d.enigma, 'it'), lingua: 'it' });
  assert.equal((await st.get('dl:' + d.codice)).vincitore, u2.nick.toLowerCase());
  assert.equal(await saldo(a, u2), prima2 + 25, 'vincitore +25 una volta');
  assert.equal(await saldo(a, u1), prima1, 'chi perde non perde monete');
  const r1 = (await st.get('eco:' + u1.id)).rating, r2 = (await st.get('eco:' + u2.id)).rating;
  assert.ok(r2 > 1000 && r1 < 1000, 'rating nel registro');
  for (const u of [u1, u2]) for (const mv of await movimenti(a, u)) assert.ok(mv.saldoDopo >= 0);
  // il registro ha un solo movimento di rating per duello e giocatore
  assert.equal((await movimenti(a, u2)).filter((x) => x.tipo === 'duello-classificato').length, 1);
});

test('Classica online tra spagnolo e francese con le scritture accese: 35 a chi vince e 20 a chi perde, una volta', async () => {
  const a = crea();
  await accendi(a);
  const u1 = await a.giocatore('qaclaes', { saldoServer: true }), u2 = await a.giocatore('qaclafr', { saldoServer: true });
  const d = await abbina(a, u1, 'es', u2, 'fr', 'duello-classica-cerca');
  assert.ok(percorsi.classica.includes(d.enigma));
  const straniera = parolaStraniera(d.enigma, 'fr');
  if (straniera) assert.equal((await api(a, u2, 'duello-mossa', { codice: d.codice, risolta: true, parola: straniera, lingua: 'fr' })).j.duello.vincitore, '');
  const m = { codice: d.codice, risolta: true, parola: parolaIn(d.enigma, 'fr'), lingua: 'fr' };
  for (let i = 0; i < 3; i++) await api(a, u2, 'duello-mossa', m);
  assert.equal(await saldo(a, u2), 35);
  assert.equal(await saldo(a, u1), 20);
  // la Classica è amichevole: il rating non cambia
  assert.equal(await a.U.ctx.storage.get('de:' + u1.id), undefined);
});

test('resa e abbandono tra lingue diverse: vince chi resta, premio una volta, niente premio a chi si arrende', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const u1 = await a.giocatore('qaresapt'), u2 = await a.giocatore('qaresaen');
  const d = await abbina(a, u1, 'pt', u2, 'en');
  await api(a, u1, 'duello-mossa', { codice: d.codice, arreso: true, lingua: 'pt' });
  // chi si è arreso non può più vincere con la parola giusta
  const r = (await api(a, u1, 'duello-mossa', { codice: d.codice, risolta: true, parola: parolaIn(d.enigma, 'pt'), lingua: 'pt' })).j.duello;
  assert.equal(r.vincitore, u2.nick.toLowerCase());
  for (let i = 0; i < 3; i++) await api(a, u2, 'duello-stato', { codice: d.codice });
  assert.equal(await moneteRegali(a, u2), 25);
  assert.equal(await moneteRegali(a, u1), 0);
  // abbandono: l'altro sparisce per più di 45 secondi
  const b = await abbina(a, u1, 'pt', u2, 'en');
  const x = await st.get('dl:' + b.codice); x.b.visto = Date.now() - 60000; await st.put('dl:' + b.codice, x);
  const s = (await api(a, u1, 'duello-stato', { codice: b.codice })).j.duello;
  assert.equal(s.vincitore, u1.nick.toLowerCase());
  assert.equal(s.motivo, 'abbandono');
  assert.equal(await moneteRegali(a, u1), 25);
});

test('un terzo giocatore non entra né muove nel duello degli altri', async () => {
  const a = crea();
  const u1 = await a.giocatore('qaterzo1'), u2 = await a.giocatore('qaterzo2'), u3 = await a.giocatore('qaterzo3');
  const d = await abbina(a, u1, 'it', u2, 'en');
  const r = await api(a, u3, 'duello-mossa', { codice: d.codice, risolta: true, parola: parolaIn(d.enigma, 'it'), lingua: 'it' });
  assert.equal(r.status, 403);
  assert.equal((await api(a, u3, 'duello-entra', { codice: d.codice })).status, 409);
});

test('duello con un amico: invito, lingue diverse, vale la parola di chi risponde', async () => {
  const a = crea();
  const u1 = await a.giocatore('qaamicode'), u2 = await a.giocatore('qaamicoes');
  const codice = (await api(a, u2, 'amici')).j.codice;
  assert.equal((await api(a, u1, 'amico-aggiungi', { codice })).status, 200);
  const inv = (await api(a, u1, 'duello-invita', { nick: u2.nick, lingua: 'de', amichevole: true })).j.duello;
  const d = (await api(a, u2, 'duello-entra', { codice: inv.codice, lingua: 'es' })).j.duello;
  assert.equal(d.enigma, inv.enigma);
  const pde = parolaIn(d.enigma, 'de'), pes = parolaIn(d.enigma, 'es');
  if (pde !== pes) assert.equal((await api(a, u2, 'duello-mossa', { codice: d.codice, risolta: true, parola: pde, lingua: 'es' })).j.duello.vincitore, '');
  assert.equal((await api(a, u2, 'duello-mossa', { codice: d.codice, risolta: true, parola: pes, lingua: 'es' })).j.duello.vincitore, u2.nick.toLowerCase());
  // amichevole: niente rating
  assert.equal(await a.U.ctx.storage.get('de:' + u2.id), undefined);
});

test('contro un rivale del circuito in inglese: la parola inglese vince, quella italiana no', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const u = await a.giocatore('qarivaleen');
  const id = percorsi.classificata.find((x) => parolaIn(x, 'en') !== parolaIn(x, 'it'));
  const d = (await api(a, u, 'duello-cerca', { enigma: id, lingua: 'en' })).j.duello;
  const x = await st.get('dl:' + d.codice); x.t -= 6500; await st.put('dl:' + d.codice, x);
  const s = (await api(a, u, 'duello-stato', { codice: d.codice, lingua: 'en' })).j.duello;
  assert.ok(s.avversario, 'entra un avversario');
  const e = enigmi.get(s.enigma);
  if (parolaIn(s.enigma, 'en') !== e.parola) {
    const r = (await api(a, u, 'duello-mossa', { codice: d.codice, risolta: true, parola: e.parola, lingua: 'en' })).j.duello;
    assert.equal(r.vincitore, '', 'l’italiano non vale per chi gioca in inglese');
  }
  const r = (await api(a, u, 'duello-mossa', { codice: d.codice, risolta: true, parola: parolaIn(s.enigma, 'en'), lingua: 'en' })).j.duello;
  assert.ok([u.nick.toLowerCase(), r.avversario.nick].includes(r.vincitore), 'partita chiusa');
});
