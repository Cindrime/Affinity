import test from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';
import { miraFinta } from './mira-finta.mjs';
import { controllaLingua, parolaValida } from '../eco/proposte_lingue.js';
import { temaSettimana, adattoAlTema } from '../eco/tema_settimana.js';

test('controlli automatici delle proposte in ogni lingua', () => {
  assert.ok(parolaValida('schadenfreude', 'de')); assert.ok(parolaValida('größe', 'de'));
  assert.ok(!parolaValida('größe', 'it'));
  const buoni = ['Mi trovi nei boschi.', 'Ho un cappello.', 'Cresco dopo la pioggia.', 'Alcuni di me sono velenosi.', 'Si raccoglie in autunno e si cucina.'];
  assert.deepEqual(controllaLingua('it', ['fungo'], buoni).errori, []);
  assert.match(controllaLingua('it', ['fungo'], [...buoni.slice(0, 4), 'Un fungo porcino.']).errori[0], /radice/);
  assert.doesNotMatch(controllaLingua('en', ['mushroom'], [...buoni.slice(0, 4), 'It has 3 parts since 1990.']).errori.join(), /numer|cifre/, 'numeri e date ammessi');
  assert.match(controllaLingua('it', ['fungo'], buoni, { tipi: ['gioco', 'fatto', 'fatto', 'fatto', 'fatto'] }).errori[0], /3 e 4/);
  assert.match(controllaLingua('fr', ['champignon'], buoni, { tipi: ['fatto', 'fatto', 'gioco', 'fatto', 'fatto'], ritraduzioni: [] }).errori[0], /ritraduzione/);
});

test('tema della settimana: Natale a dicembre, giro fisso le altre settimane', () => {
  assert.equal(temaSettimana(new Date('2026-12-15T10:00:00Z')).id, 'natale');
  const a = temaSettimana(new Date('2027-03-02T10:00:00Z')), b = temaSettimana(new Date('2027-03-04T10:00:00Z'));
  assert.equal(a.id, b.id, 'stesso tema per tutta la settimana');
  assert.notEqual(a.id, temaSettimana(new Date('2027-03-09T10:00:00Z')).id);
  assert.ok(adattoAlTema({ categoria: 'Spazio e astronomia' }, { id: 'spazio' }));
  assert.ok(adattoAlTema({ temi: ['cucina'] }, { id: 'cucina' }));
  assert.ok(!adattoAlTema({ categoria: 'Cucina' }, { id: 'spazio' }));
});

test('proposta in tedesco: schede in 6 lingue, etichetta, approvazione con la versione italiana', async () => {
  const risposta = {
    madre: { parola: 'fungo', fatti: ['a', 'b', 'c', 'd', 'e'] }, portata: 'internazionale', motivoPortata: 'parola comune ovunque', categoria: 'natura', difficolta: 'normal',
    lingue: Object.fromEntries(['it', 'en', 'es', 'pt', 'fr', 'de'].map((l) => [l, {
      accettate: [l === 'it' ? 'fungo' : l === 'de' ? 'pilz' : 'x' + l], indizi: ['Vivo nel bosco.', 'Ho un cappello.', 'Cresco dopo la pioggia.', 'Alcuni sono velenosi.', 'Si raccoglie in autunno.'],
      tipi: ['fatto', 'fatto', 'immagine', 'fatto', 'fatto'], ritraduzioni: ['', '', '', '', ''], spiegazioni: ['s1', 's2', 's3', 's4', 's5'] }])),
  };
  const attese = [];
  const m = miraFinta(() => JSON.stringify(risposta));
  const a = crea(m.env);
  a.R.ctx.waitUntil = (p) => attese.push(p);
  const admin = await a.giocatore('admin1', { admin: true });
  const g = await a.giocatore('hans');
  const r = await a.chiama('/api/enigma-proponi', { token: g.token, corpo: { parola: 'pilz', lingua: 'de', indizi: ['Ich wohne im Wald.', 'Ich habe einen Hut.', 'Ich wachse nach dem Regen.', 'Manche sind giftig.', 'Man sammelt mich im Herbst.'] } });
  assert.equal(r.status, 200);
  await Promise.all(attese);
  const p = await a.R.ctx.storage.get('pr:000000001');
  assert.equal(p.lingua, 'de'); assert.equal(p.schede.portata, 'internazionale'); assert.equal(p.schede.semaforo.tutto, 'verde');
  const rev = (await a.chiama('/api/gestione/enigmi?filtro=nuovi', { token: admin.token })).j.enigmi.find((x) => x.id === p.id);
  assert.equal(rev.lingua, 'de'); assert.equal(rev.portata, 'internazionale'); assert.ok(rev.lingue.fr);
  assert.equal((await a.chiama('/api/gestione/proposta-decidi', { token: admin.token, corpo: { id: p.id, azione: 'approva' } })).status, 200);
  const e = (await a.chiama('/api/enigmi?approvati=1')).j.enigmi.find((x) => x.propostaId === p.id);
  assert.equal(e.parola, 'fungo', 'nel gioco italiano entra la versione italiana');
  assert.deepEqual(e.spiegazioni, ['s1', 's2', 's3', 's4', 's5']);
  assert.equal(e.portata, 'internazionale');
  m.ripristina();
});

test('proposta con Mira spenta: resta in attesa e il cron la prepara quando Mira torna', async (t) => {
  const risposta = { madre: { parola: 'fungo', fatti: ['a'] }, portata: 'it', categoria: 'natura', difficolta: 'normal',
    lingue: { it: { accettate: ['fungo'], indizi: ['Vivo nel bosco.', 'Ho un cappello.', 'Cresco dopo la pioggia.', 'Alcuni sono velenosi.', 'Si raccoglie in autunno.'],
      tipi: ['fatto', 'fatto', 'immagine', 'fatto', 'fatto'], ritraduzioni: ['', '', '', '', ''], spiegazioni: ['s1', 's2', 's3', 's4', 's5'] } } };
  const m = miraFinta(() => JSON.stringify(risposta)); t.after(m.ripristina);
  m.spegni();
  const attese = [];
  const a = crea(m.env);
  a.R.ctx.waitUntil = (p) => attese.push(p);
  const g = await a.giocatore('lucia');
  assert.equal((await a.chiama('/api/enigma-proponi', { token: g.token, corpo: { parola: 'fungo', lingua: 'it', indizi: ['Vivo nel bosco.', 'Ho un cappello.', 'Cresco dopo la pioggia.', 'Alcuni sono velenosi.', 'Si raccoglie in autunno.'] } })).status, 200);
  await Promise.all(attese);
  assert.equal((await a.R.ctx.storage.get('pr:000000001')).schede, undefined);
  const ora = Date.now();
  assert.deepEqual(await a.R.riprovaProposte(ora + 60 * 60000), { riprovate: 0 }, 'Mira ancora spenta: niente tentativi');
  m.accendi();
  assert.deepEqual(await a.R.riprovaProposte(ora + 5 * 60000), { riprovate: 0 }, 'aspetta 30 minuti dal tentativo');
  assert.deepEqual(await a.R.riprovaProposte(ora + 60 * 60000), { riprovate: 1 });
  assert.equal((await a.R.ctx.storage.get('pr:000000001')).schede.semaforo.tutto, 'verde');
});

test('etichetta cambiata dall\'admin con un tocco', async () => {
  const a = crea();
  const admin = await a.giocatore('admin1', { admin: true });
  assert.equal((await a.chiama('/api/gestione/portata', { token: admin.token, corpo: { id: 'gen-0081176623181d6a7881', portata: 'xx' } })).status, 400);
  assert.equal((await a.chiama('/api/gestione/portata', { token: admin.token, corpo: { id: 'gen-0081176623181d6a7881', portata: 'it' } })).status, 200);
  const m = (await a.chiama('/api/catalogo-modifiche')).j;
  assert.equal(m.portate['gen-0081176623181d6a7881'].portata, 'it');
});
