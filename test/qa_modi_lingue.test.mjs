// QA 7/12/2026: Solo, lega, club, Daily, archivio ed elenco enigmi per giocatori delle 6 lingue,
// più i controlli di economia sulle rotte che danno monete (ripetizioni, monete dal nulla).
import test from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';
import { enigmi, percorsi, inLingua } from '../eco/percorsi.js';
import { LINGUE, api, accendi, saldo, regali, moneteRegali, parolaIn, parolaStraniera } from './qa_aiuti.mjs';

test('Solo: i dieci enigmi valgono in ognuna delle 6 lingue, anche cambiando lingua a metà', async () => {
  const a = crea();
  for (const lg of LINGUE) {
    const u = await a.giocatore('qasolo' + lg, { esperto: false });
    const soluzioni = Object.fromEntries(percorsi.solo.map((id) => [id, parolaIn(id, lg)]));
    assert.equal((await api(a, u, 'percorso', { soluzioni, lingua: lg })).j.solo.length, 10, lg);
  }
  const u = await a.giocatore('qasolomisto', { esperto: false });
  const misto = Object.fromEntries(percorsi.solo.map((id, i) => [id, parolaIn(id, LINGUE[i % 6]).toUpperCase()]));
  assert.equal((await api(a, u, 'percorso', { soluzioni: misto })).j.solo.length, 10);
  // una risposta sbagliata ferma il percorso lì
  const v = await a.giocatore('qasolostop', { esperto: false });
  const rotto = { ...misto, [percorsi.solo[3]]: 'sbagliatissima' };
  assert.equal((await api(a, v, 'percorso', { soluzioni: rotto })).j.solo.length, 3);
});

test('lega: la parola della propria lingua conta una volta, quella di un’altra lingua no', async () => {
  const a = crea();
  for (const lg of ['en', 'es', 'pt', 'fr', 'de', 'it']) {
    const u = await a.giocatore('qalega' + lg);
    const id = percorsi.classica.find((x) => parolaStraniera(x, lg));
    const base = { risolta: true, indizi: 2, secondi: 30, enigma: id, lingua: lg };
    const straniera = parolaStraniera(id, lg);
    let r = (await api(a, u, 'lega-partita', { ...base, parola: straniera })).j;
    assert.equal(r.contata, false, `${lg}: «${straniera}» non vale`);
    r = (await api(a, u, 'lega-partita', { ...base, parola: parolaIn(id, lg) })).j;
    assert.notEqual(r.contata, false, `${lg}: «${parolaIn(id, lg)}» vale`);
    r = (await api(a, u, 'lega-partita', { ...base, parola: parolaIn(id, lg) })).j;
    assert.equal(r.contata, false, 'la stessa parola non conta due volte');
    const lega = (await api(a, u, 'lega')).j;
    assert.equal(lega.membri.find((x) => x.io).punti, 50, 'punti una volta sola');
  }
});

test('club: l’enigma del giorno vale risolto in tedesco, non con la parola italiana', async () => {
  const a = crea(), x = await a.giocatore('qaclubde'), y = await a.giocatore('qaclubit'), z = await a.giocatore('qaclubfr');
  assert.equal((await api(a, x, 'club-crea', { nome: 'Lingue Unite' })).status, 200);
  for (const u of [y, z]) assert.equal((await api(a, u, 'club-entra', { nome: 'Lingue Unite' })).status, 200);
  const id = percorsi.classica.find((k) => parolaIn(k, 'de') !== parolaIn(k, 'it'));
  await api(a, x, 'club-enigma', { enigma: id });
  assert.equal((await api(a, x, 'club-enigma', { id, risolta: true, parola: parolaIn(id, 'it'), lingua: 'de' })).status, 409);
  assert.equal((await api(a, x, 'club-enigma', { id, risolta: true, parola: parolaIn(id, 'de'), lingua: 'de' })).status, 200);
  // metà del club (2 su 3): premio di 20 a tutti, una volta sola anche ripetendo
  const m = { id, risolta: true, parola: parolaIn(id, 'it'), lingua: 'it' };
  await Promise.all([api(a, y, 'club-enigma', m), api(a, y, 'club-enigma', m)]);
  await api(a, z, 'club-enigma', { id, risolta: true, parola: parolaIn(id, 'fr'), lingua: 'fr' });
  for (const u of [x, y, z]) assert.equal((await regali(a, u)).filter((r) => r.monete === 20).length, 1, u.nick);
});

// enigmi della Raccolta: con le 6 lingue (come gli enigmi v2 di Mira) o vecchi solo in italiano
function lingueDi(e) { return Object.fromEntries(LINGUE.map((l) => [l, { accettate: [inLingua(e, l).parola], indizi: inLingua(e, l).indizi.slice(0, 5) }])); }
async function metti(a, lista) {
  a.R.ctx.waitUntil ??= () => {}; // le spiegazioni del Daily (Workers AI) qui non si scrivono
  const st = a.R.ctx.storage;
  // get con un elenco di chiavi (come nei Durable Object): restituisce una Map
  if (!st.multi) { const get = st.get; st.get = async (k) => Array.isArray(k) ? new Map((await Promise.all(k.map(async (x) => [x, await get(x)]))).filter(([, v]) => v !== undefined)) : get(k); st.multi = true; } let n = (await st.get('qN')) || 0; const ids = [];
  for (const { e, lingue } of lista) {
    const id = 'aehtra-' + (++n);
    await st.put('q:' + String(n).padStart(9, '0'), { id, parola: e.parola, forme: e.forme || [], indizi: e.indizi.slice(0, 5), difficolta: 'normal', stato: 'ok', creato: '2026-11-0' + (1 + (n % 9)) + 'T10:00:00Z', ...(lingue ? { lingue } : {}) });
    ids.push(id);
  }
  await st.put('qN', n);
  return ids;
}

test('Daily: prima gli enigmi tradotti in 6 lingue, poi quelli solo in italiano', { todo: 'la correzione del server è nella PR 71 (Daily solo se in 6 lingue): togliere il todo dopo l\'unione' }, async () => {
  const a = crea(), cat = percorsi.weekend.map((id) => enigmi.get(id));
  // prima tre vecchi senza traduzioni, poi tre con le 6 lingue
  const vecchi = await metti(a, cat.slice(0, 3).map((e) => ({ e })));
  const nuovi = await metti(a, cat.slice(3, 6).map((e) => ({ e, lingue: lingueDi(e) })));
  const d = (await a.chiama('/api/daily')).j;
  assert.ok(nuovi.includes(d.enigma.id), 'Daily tradotto: ' + d.enigma.id);
  for (const l of LINGUE) assert.ok(d.enigma.lingue[l].indizi.length >= 5, l);
  // stessa risposta per tutti, qualunque lingua chieda il telefono
  assert.equal((await a.chiama('/api/daily?lingua=en')).j.enigma.id, d.enigma.id);
  // la coda dei prossimi giorni: prima i tradotti
  const coda = await a.R.ctx.storage.get('dyCoda');
  assert.deepEqual(coda.slice(0, 2).sort(), nuovi.filter((x) => x !== d.enigma.id).sort());
  void vecchi;
});

test('Daily: esito una volta sola a testa, giorno e enigma decisi dal server; archivio senza oggi', async () => {
  const a = crea(), cat = percorsi.weekend.map((id) => enigmi.get(id));
  await metti(a, cat.slice(0, 4).map((e) => ({ e, lingue: lingueDi(e) })));
  const u = await a.giocatore('qadaily');
  const d = (await a.chiama('/api/daily')).j;
  const esito = { enigma: d.enigma.id, risolta: true, indizi: 2, tentativi: 4, secondi: 40 };
  const r1 = (await a.chiama('/api/daily/esito', { token: u.token, corpo: esito })).j;
  const r2 = (await a.chiama('/api/daily/esito', { token: u.token, corpo: { ...esito, indizi: 1, tentativi: 1 } })).j;
  assert.equal(r1.ripetuta, false); assert.equal(r2.ripetuta, true);
  assert.equal(r2.primi[0].indizi, 2, 'il secondo invio non migliora il risultato');
  assert.equal(r1.primi[0].chi, '@qadaily');
  // enigma diverso da quello di oggi: sospetto, fuori classifica
  const v = await a.giocatore('qadaily2');
  const r3 = (await a.chiama('/api/daily/esito', { token: v.token, corpo: { ...esito, enigma: 'aehtra-999' } })).j;
  assert.equal(r3.sospetto, 'enigma diverso da quello di oggi');
  assert.equal(r3.posizione, null);
  // archivio: i giorni passati con le loro traduzioni, mai oggi
  const st = a.R.ctx.storage, ieri = new Date(Date.parse(d.giorno + 'T12:00:00Z') - 86400000).toISOString().slice(0, 10);
  await st.put('dy:' + ieri, 'aehtra-1');
  const ar = (await a.chiama('/api/daily/archivio')).j;
  assert.ok(ar.giorni.every((x) => x.giorno !== d.giorno));
  assert.equal(ar.giorni.find((x) => x.giorno === ieri).enigma.lingue.de.accettate[0], inLingua(cat[0], 'de').parola);
});

test('elenco enigmi per i telefoni: tradotti con le 6 lingue; Daily e riservati mai prima del tempo', async () => {
  const a = crea(), cat = percorsi.weekend.map((id) => enigmi.get(id));
  const ids = await metti(a, cat.slice(0, 6).map((e) => ({ e, lingue: lingueDi(e) })));
  await a.R.ctx.storage.put('ris:' + ids[5], { dest: 'tornei' });
  const d = (await a.chiama('/api/daily')).j.enigma.id;
  const l = (await a.chiama('/api/enigmi?approvati=1')).j.enigmi;
  const visti = new Set(l.map((x) => x.id));
  assert.ok(!visti.has(d), 'il Daily di oggi non si distribuisce');
  assert.ok(!visti.has(ids[5]), 'i riservati ai tornei non si distribuiscono');
  for (const x of l) for (const lg of LINGUE) assert.ok(x.lingue[lg], x.id + ' ' + lg);
  assert.equal((await a.chiama('/api/enigmi?tutti=1')).status, 403);
});

test('economia: regalo ad un amico esce dal saldo, mai sotto zero, tetto di 300 al giorno', async () => {
  const a = crea(); await accendi(a);
  const x = await a.giocatore('qaregala', { monete: 250, saldoServer: true }), y = await a.giocatore('qaricevi', { saldoServer: true });
  const codice = (await api(a, y, 'amici')).j.codice;
  await api(a, x, 'amico-aggiungi', { codice });
  const r = await Promise.all([1, 2, 3].map(() => api(a, x, 'regala-monete', { nick: y.nick, monete: 100 })));
  const ok = r.filter((q) => q.status === 200).length;
  assert.equal(ok, 2, 'tre richieste insieme da 100 con 250 monete: due passano');
  assert.equal(await saldo(a, x), 50);
  assert.equal(await saldo(a, y), 200, 'il destinatario riceve quanto esce');
  assert.equal((await api(a, x, 'regala-monete', { nick: y.nick, monete: 100 })).status, 402, 'saldo insufficiente');
  assert.equal(await saldo(a, x), 50);
});

test('economia: partite idempotenti e tetto giornaliero anche con enigmi inventati', async () => {
  const a = crea(); await accendi(a);
  const u = await a.giocatore('qapartite', { saldoServer: true });
  const p = (i, enigma = 'finto-' + i) => api(a, u, 'partita-esito', { partita: 'qa-partita-' + i, enigma, risolta: true, tentativi: 1, indizi: 1, secondi: 20, extraSvelati: 0 });
  const r = await Promise.all([p(1), p(1), p(1)]);
  assert.equal(r.filter((x) => x.j.duplicato === false).length, 1);
  const dopoUna = await saldo(a, u);
  await p(2, 'finto-1');
  assert.equal(await saldo(a, u), dopoUna, 'lo stesso enigma non paga due volte');
  for (let i = 3; i < 200; i++) await p(i);
  assert.ok(await saldo(a, u) <= 600, 'tetto giornaliero: ' + await saldo(a, u));
});

// Buchi di monete chiusi il 7/12 (prima erano «todo»).
test('economia: il 2 contro 2 con i simulati non dà monete a chi dice di aver risolto senza risposta', async () => {
  const a = crea(); await accendi(a);
  const u = await a.giocatore('qastanza', { saldoServer: true });
  const prima = await saldo(a, u);
  const ids = percorsi.classica.slice(0, 3);
  const vero = Date.now;
  try {
    let t = vero();
    // tre stanze di fila (i simulati a volte vincono): nessuna risposta mandata, solo «risolta»
    for (let k = 0; k < 3; k++) {
      const s = (await api(a, u, 'stanza-crea', { modo: '2v2', enigmi: ids })).j.stanza;
      await api(a, u, 'stanza-avvia', { codice: s.codice });
      for (let r = 0; r < 3; r++) {
        t += 10000; Date.now = () => t;
        await api(a, u, 'stanza-mossa', { codice: s.codice, risolta: true, best: 100 });
        t += 121000; Date.now = () => t;
        await api(a, u, 'stanza-stato', { codice: s.codice });
      }
    }
  } finally { Date.now = vero; }
  assert.equal(await saldo(a, u), prima, 'monete ricevute: ' + (await saldo(a, u) - prima));
});

test('economia: una sfida tra amici non dà 30 monete senza una partita verificata', async () => {
  const a = crea(); await accendi(a);
  const x = await a.giocatore('qasfida1', { saldoServer: true }), y = await a.giocatore('qasfida2', { saldoServer: true });
  await api(a, x, 'amico-aggiungi', { codice: (await api(a, y, 'amici')).j.codice });
  for (let i = 0; i < 5; i++) {
    assert.equal((await api(a, x, 'sfida-crea', { nick: y.nick, enigma: 'inventato-' + i })).j.errore, 'Enigma sconosciuto.');
    const sf = (await api(a, x, 'sfida-crea', { nick: y.nick, enigma: percorsi.classica[i] })).j.sfida;
    await api(a, y, 'sfida-esito', { id: sf.id, risolta: false, indizi: 5, tentativi: 9, secondi: 100 });
    await api(a, x, 'sfida-esito', { id: sf.id, risolta: true, indizi: 1, tentativi: 1, secondi: 10 });
  }
  assert.equal(await saldo(a, x), 0, 'monete create: ' + await saldo(a, x));
});

test('economia: la sfida vinta con la parola giusta paga 30, al massimo 3 volte al giorno', async () => {
  const a = crea(); await accendi(a);
  const x = await a.giocatore('qasfida3', { saldoServer: true }), y = await a.giocatore('qasfida4', { saldoServer: true });
  await api(a, x, 'amico-aggiungi', { codice: (await api(a, y, 'amici')).j.codice });
  for (let i = 0; i < 5; i++) {
    const id = percorsi.classica[i];
    const sf = (await api(a, x, 'sfida-crea', { nick: y.nick, enigma: id })).j.sfida;
    await api(a, y, 'sfida-esito', { id: sf.id, risolta: false, indizi: 5, tentativi: 9, secondi: 100 });
    const r = await api(a, x, 'sfida-esito', { id: sf.id, risolta: true, indizi: 1, tentativi: 1, secondi: 10, parola: parolaIn(id, 'de'), lingua: 'de' });
    assert.equal(r.j.sfida.esito, 'vinta');
  }
  assert.equal(await saldo(a, x), 90, 'tre premi da 30: ' + await saldo(a, x));
});

test('economia: il 2 contro 2 paga ancora chi risolve davvero (parola nella sua lingua)', async () => {
  const a = crea(); await accendi(a);
  const u = await a.giocatore('qastanza2', { saldoServer: true });
  const prima = await saldo(a, u);
  const ids = percorsi.classica.slice(0, 3);
  assert.equal((await api(a, u, 'stanza-crea', { modo: '2v2', enigmi: ['inventato-1', 'inventato-2', 'inventato-3'] })).j.errore, 'Enigma sconosciuto.');
  const vero = Date.now;
  let vinte = 0;
  try {
    let t = vero();
    for (let k = 0; k < 3; k++) {
      const s = (await api(a, u, 'stanza-crea', { modo: '2v2', enigmi: ids })).j.stanza;
      await api(a, u, 'stanza-avvia', { codice: s.codice });
      for (let r = 0; r < 3; r++) {
        t += 10000; Date.now = () => t;
        await api(a, u, 'stanza-mossa', { codice: s.codice, risolta: true, best: 100, parola: parolaIn(ids[r], 'fr'), lingua: 'fr' });
        t += 121000; Date.now = () => t;
        const st = (await api(a, u, 'stanza-stato', { codice: s.codice })).j.stanza;
        if (r === 2 && st && st.finito && st.vinto) vinte++;
      }
    }
  } finally { Date.now = vero; }
  const preso = await saldo(a, u) - prima;
  assert.ok(preso > 0 && preso % 40 === 0, 'monete: ' + preso);
});

test('testi del server: chi gioca in inglese riceve messaggi in italiano', { todo: 'il server non conosce la lingua del giocatore: errori, posta e attività sono solo in italiano' }, async () => {
  const a = crea();
  const u = await a.giocatore('qatesti');
  const r = await a.chiama('/api/acc/club-crea', { token: u.token, corpo: { nome: 'x' }, intestazioni: { 'accept-language': 'en-US' } });
  assert.doesNotMatch(r.j.errore, /caratteri/);
  void moneteRegali;
});
