// Enigmi solo in alcune lingue (25/12/2026, Andrei: «se gli enigmi sono solo in 4 lingue, compaiono solo per quelle 4
// lingue», «anche nelle partite online»): pannello, duelli, stanze, sfide e tornei.
import test from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';
import { baseDi, copre, haLingua, lingueDi, parolaComune } from '../eco/lingue_enigma.js';
import { enigmi, enigmiV2, inLingua, percorsi, rispostaEsatta, formeIn, vaBenePer } from '../eco/percorsi.js';
import { INTERRUTTORI } from '../eco/interruttori.js';

const PAROLE = { it: 'bradipo', en: 'sloth', es: 'perezoso', pt: 'preguiça', fr: 'paresseux', de: 'faultier' };
const versione = (l, n = '') => ({ accettate: [PAROLE[l] + n], indizi: [1, 2, 3, 4, 5].map((i) => l + ' indizio ' + i) });
/** Una scheda approvata con queste lingue; la prima è quella di base. [n] distingue le parole. */
function scheda(num, lingue, n = '') {
  const [base] = lingue, x = versione(base, n);
  return { id: 'aehtra-' + num, stato: 'ok', origine: 'mira-v2', portata: 'internazionale', parola: x.accettate[0], indizi: x.indizi, forme: x.accettate,
    ...(base === 'it' ? {} : { lingua: base, parolaIt: PAROLE.it + n }), lingue: Object.fromEntries(lingue.map((l) => [l, versione(l, n)])) };
}
const metti = (a, v) => a.R.ctx.storage.put('q:' + v.id.slice(7).padStart(9, '0'), v);
const api = async (a, u, rotta, corpo = {}) => {
  const r = await a.chiama('/api/acc/' + rotta, { token: u.token, corpo });
  assert.equal(r.status, 200, rotta + ' ' + JSON.stringify(r.j));
  return r.j;
};

test('lingue di una scheda: base, traduzioni, etichetta di una lingua sola', () => {
  const quattro = scheda(1, ['it', 'es', 'fr', 'de']), inglese = scheda(2, ['en', 'de']);
  assert.deepEqual(lingueDi(quattro), ['it', 'es', 'fr', 'de']);
  assert.ok(copre(quattro, ['it', 'fr']) && !copre(quattro, ['it', 'en']));
  assert.equal(baseDi(inglese), 'en');
  assert.ok(!haLingua(inglese, 'it') && haLingua(inglese, 'en'));
  assert.equal(parolaComune(inglese), 'bradipo');
  assert.equal(inLingua(inglese, 'en'), inglese);
  assert.equal(inLingua(inglese, 'de').parola, 'faultier');
  assert.ok(rispostaEsatta(formeIn(inglese, 'en'), 'Sloth', 'en'));
  assert.deepEqual(lingueDi({ ...quattro, portata: 'fr' }), ['fr']);
  assert.deepEqual(lingueDi({ parola: 'x', indizi: ['a', 'b', 'c'] }), ['it'], 'le schede vecchie sono italiane');
});

for (const rotta of ['duello-cerca', 'duello-classica-cerca'])
  test(rotta + ': esce tra chi ha quella lingua, mai con chi non ce l’ha', async () => {
    const a = crea(), it = await a.giocatore('Roma'), de = await a.giocatore('Berlin'), en = await a.giocatore('London');
    await metti(a, scheda(901, ['it', 'es', 'fr', 'de']));
    const partita = async (x, lx, y, ly) => {
      const d = (await api(a, x, rotta, { enigma: 'aehtra-901', lingua: lx })).duello;
      assert.equal(d.enigma === 'aehtra-901', lx !== 'en', 'chi apre la ricerca vede solo enigmi della sua lingua');
      const e = (await api(a, y, rotta, { lingua: ly })).duello;
      assert.equal(e.codice, d.codice);
      await a.U.ctx.storage.delete('dl:' + d.codice);
      for (const u of [x, y]) await a.U.ctx.storage.delete('dvis:' + u.id);
      return e;
    };
    const conTedesco = await partita(it, 'it', de, 'de');
    assert.equal(conTedesco.enigma, 'aehtra-901');
    assert.equal(conTedesco.enigmaDati.parola, 'faultier');
    for (const [x, lx, y, ly] of [[it, 'it', en, 'en'], [en, 'en', it, 'it']]) {
      const d = await partita(x, lx, y, ly);
      assert.notEqual(d.enigma, 'aehtra-901');
      assert.ok(vaBenePer(d.enigma, ['it', 'en']));
    }
  });

test('un enigma senza italiano: due inglesi lo giocano e lo risolvono in inglese', async () => {
  const a = crea(), x = await a.giocatore('Leeds'), y = await a.giocatore('York');
  await metti(a, scheda(902, ['en', 'de']));
  const d = (await api(a, x, 'duello-crea', { enigma: 'aehtra-902', lingua: 'en' })).duello;
  assert.equal(d.enigma, 'aehtra-902');
  const e = (await api(a, y, 'duello-entra', { codice: d.codice, lingua: 'en' })).duello;
  assert.equal(e.enigma, 'aehtra-902');
  assert.deepEqual([e.enigmaDati.parola, e.enigmaDati.lingua, e.enigmaDati.indizi[0]], ['sloth', 'en', 'en indizio 1']);
  const mossa = (parola) => api(a, y, 'duello-mossa', { codice: d.codice, risolta: true, parola, lingua: 'en' });
  assert.equal((await mossa('bradipo')).duello.vincitore, '');
  assert.equal((await mossa('sloth')).duello.vincitore, 'york');
});

test('invito e rivale simulato: conta anche la lingua di chi non sta scrivendo', async () => {
  const a = crea(), st = a.U.ctx.storage, x = await a.giocatore('Leeds'), y = await a.giocatore('Roma');
  await metti(a, scheda(903, ['en', 'de']));
  await st.put('u:' + y.id, { ...(await st.get('u:' + y.id)), lingua: 'it' });
  await st.put('am:' + x.id, [y.id]);
  const inv = (await api(a, x, 'duello-invita', { nick: 'roma', enigma: 'aehtra-903', lingua: 'en' })).duello;
  assert.ok(vaBenePer(inv.enigma, ['en', 'it']), inv.enigma);
  // il rivale ragiona in italiano: se chi aspetta aveva un enigma senza italiano, si cambia quando la partita parte
  let d = (await api(a, x, 'duello-classica-cerca', { enigma: 'aehtra-903', lingua: 'en' })).duello;
  assert.equal(d.enigma, 'aehtra-903');
  const v = await st.get('dl:' + d.codice); v.t -= 6000; await st.put('dl:' + d.codice, v);
  d = (await api(a, x, 'duello-stato', { codice: d.codice })).duello;
  assert.equal(d.iniziato, true);
  assert.ok(vaBenePer(d.enigma, ['en', 'it']), d.enigma);
});

test('catalogo reso «solo portoghese» dall’admin: nei duelli esce solo tra portoghesi', async () => {
  const a = crea(), x = await a.giocatore('Lisboa'), y = await a.giocatore('Porto'), z = await a.giocatore('Roma');
  const id = percorsi.classica[0];
  await a.R.ctx.storage.put('pt:' + id, { portata: 'pt' });
  const cerca = async (u, lingua, enigma) => (await api(a, u, 'duello-classica-cerca', { lingua, enigma })).duello;
  assert.equal((await cerca(x, 'pt', id)).enigma, id);
  assert.equal((await cerca(y, 'pt')).enigma, id);
  assert.notEqual((await cerca(z, 'it', id)).enigma, id);
});

test('stanze: prima di partire si cambiano solo gli enigmi che mancano a qualcuno', async () => {
  const a = crea(), [x, y, z] = [await a.giocatore('Uno'), await a.giocatore('Due'), await a.giocatore('Tre')];
  await metti(a, scheda(904, ['it', 'es'], 'uno'));
  const proposti = ['aehtra-904', ...percorsi.classica.filter((id) => vaBenePer(id, ['it', 'de'])).slice(0, 4)];
  const stanza = async (lingue) => {
    const { codice } = (await api(a, x, 'stanza-crea', { modo: 'battaglia', enigmi: proposti, lingua: lingue[0] })).stanza;
    await api(a, y, 'stanza-entra', { codice, lingua: lingue[1] });
    await api(a, z, 'stanza-entra', { codice, lingua: lingue[2] });
    await api(a, x, 'stanza-avvia', { codice });
    return (await a.U.ctx.storage.get('sa:' + codice)).enigmi;
  };
  assert.deepEqual(await stanza(['it', 'es', 'it']), proposti);
  const misti = await stanza(['it', 'de', 'it']);
  assert.deepEqual(misti.slice(1), proposti.slice(1));
  assert.ok(enigmi.has(misti[0]) && vaBenePer(misti[0], ['it', 'de']));
  assert.equal(new Set(misti).size, 5);
});

test('sfida a un amico in un’altra lingua: l’enigma c’è per tutti e due', async () => {
  const a = crea(), st = a.U.ctx.storage, x = await a.giocatore('Uno'), y = await a.giocatore('Due');
  await metti(a, scheda(905, ['it', 'es']));
  await st.put('am:' + x.id, [y.id]);
  const sfida = async (lingua) => {
    await st.put('u:' + y.id, { ...(await st.get('u:' + y.id)), lingua });
    return (await api(a, x, 'sfida-crea', { nick: 'due', enigma: 'aehtra-905', lingua: 'it' })).sfida.enigma;
  };
  assert.equal(await sfida('es'), 'aehtra-905');
  assert.ok(vaBenePer(await sfida('fr'), ['it', 'fr']));
});

test('torneo tra amici: ogni iscritto trova gli enigmi nella sua lingua', async () => {
  const a = crea(), x = await a.giocatore('Uno'), y = await a.giocatore('Due');
  for (let i = 0; i < 300; i++) await metti(a, scheda(2000 + i, ['it', 'es'], String.fromCharCode(97 + i / 26, 97 + i % 26)));
  const pr = await api(a, x, 'torneo-preventivo', { formato: 'punteggio', visibilita: 'party', capienza: 8 });
  const { torneo } = await api(a, x, 'torneo-crea', { preventivo: pr.nonce, lingua: 'it' });
  const riserva = async () => { const t = await a.U.ctx.storage.get('tr:' + torneo.id); return [...t.enigmi, ...t.enigmiRiserva]; };
  const prima = await riserva();
  assert.ok(prima.some((e) => !copre(e, ['fr'])), 'con un solo italiano entrano anche quelli in due lingue');
  const p = await api(a, y, 'torneo-preventivo-iscrizione', { id: torneo.id, codice: torneo.codice });
  await api(a, y, 'torneo-unisciti', { id: torneo.id, preventivo: p.nonce, lingua: 'fr' });
  await api(a, y, 'torneo-stato', { id: torneo.id, lingua: 'fr' });
  const dopo = await riserva();
  assert.equal(dopo.length, prima.length);
  assert.ok(dopo.every((e) => copre(e, ['it', 'fr'])));
  assert.equal(new Set(dopo.map((e) => e.id)).size, dopo.length);
  for (const [i, e] of prima.entries()) if (copre(e, ['it', 'fr'])) assert.equal(dopo[i].id, e.id, 'quelli buoni restano');
});

test('torneo pubblico: riservati solo se coprono le lingue; quelli sostituiti tornano liberi', async () => {
  const a = crea(), st = a.R.ctx.storage;
  const chiedi = async (q) => (await a.R.fetch(new Request('https://x/api/eco-int/torneo-enigmi?pubblico=1&' + q, { headers: { 'x-admin': a.env.AFFINITY_TOKEN } }))).json();
  for (const [n, l] of [[911, ['it', 'es']], [912, ['it', 'en']]]) { await metti(a, scheda(n, l, 'x' + n)); await st.put('ris:aehtra-' + n, { dest: 'tornei' }); }
  assert.deepEqual((await chiedi('n=1&min=1&lingue=it,es')).enigmi.map((e) => e.id), ['aehtra-911']);
  const r = await chiedi('n=1&min=1&lingue=it,en&via=aehtra-911&libera=aehtra-911');
  assert.deepEqual(r.enigmi.map((e) => e.id), ['aehtra-912']);
  assert.equal(await st.get('tu:aehtra-911'), undefined);
  assert.ok(await st.get('tu:aehtra-912'));
  const altri = await chiedi('n=5&min=5&lingue=it,pt');
  assert.ok(altri.enigmi.every((e) => copre(e, ['it', 'pt'])));
});

test('coda: senza italiano entra una volta sola; interruttore spento = solo i completi in 6', async () => {
  const a = crea();
  const manda = async (v) => (await a.R.fetch(new Request('https://x/api/enigmi-add', { method: 'POST', body: JSON.stringify([v]) }))).json();
  const { id, stato, ...nuovo } = scheda(1, ['en', 'de']);
  assert.equal((await manda(nuovo)).salvati, 1);
  assert.equal((await manda({ ...nuovo, lingua: undefined, parolaIt: undefined, parola: 'bradipo' })).salvati, 0, 'stesso concetto');
  const v = INTERRUTTORI.find((x) => x.id === 'enigmi-lingue');
  assert.equal(v.predefinito, true);
  await metti(a, scheda(921, ['it', 'es'], 'a')); await metti(a, scheda(922, ['it', 'en', 'es', 'pt', 'fr', 'de'], 'b'));
  const pool = async () => (await (await a.R.fetch(new Request('https://x/api/eco-int/duello-pool', { headers: { 'x-admin': a.env.AFFINITY_TOKEN } }))).json()).enigmi.map((e) => e.id);
  assert.deepEqual(await pool(), ['aehtra-921', 'aehtra-922']);
  await a.R.ctx.storage.put(v.chiave, { version: 1, attivo: false });
  assert.deepEqual(await pool(), ['aehtra-922']);
});

test.afterEach(() => enigmiV2.clear());
