// Duello online senza account (15/12/2026): due ospiti si sfidano, nessun premio né rating, interruttore admin.
import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {enigmi, percorsi} from '../eco/percorsi.js';

const ospite = async (a, ip = '10.0.0.1') => {
  const r = await a.chiama('/api/acc/ospite', {corpo: {lingua: 'it'}, intestazioni: {'cf-connecting-ip': ip}});
  assert.equal(r.status, 200, JSON.stringify(r.j));
  assert.match(r.j.token, /^osp[a-f0-9]{61}$/);
  assert.match(r.j.nick, /^ospite_\d{4}$/);
  return r.j;
};
const api = (a, u, rotta, corpo) => a.chiama('/api/acc/' + rotta, {token: u.token, corpo});

test('due ospiti si trovano nella Classica online e uno vince, senza monete né vittorie salvate', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const x = await ospite(a), y = await ospite(a, '10.0.0.2');
  assert.notEqual(x.nick, y.nick);
  const id = percorsi.classica[0];
  const d1 = (await api(a, x, 'duello-classica-cerca', {enigma: id})).j.duello;
  const v = await st.get('dl:' + d1.codice); v.t -= 1000; await st.put('dl:' + d1.codice, v);
  const r2 = await api(a, y, 'duello-classica-cerca', {enigma: id});
  assert.equal(r2.status, 200, JSON.stringify(r2.j));
  const d2 = r2.j.duello;
  assert.equal(d2.codice, d1.codice, 'stessa partita');
  assert.equal(d2.iniziato, true);
  assert.equal(d2.ospite, true);
  assert.equal(d2.rivincitaDisponibile, false);
  const e = enigmi.get(d2.enigma);
  const fine = (await api(a, y, 'duello-mossa', {codice: d2.codice, risolta: true, parola: e.parola, best: 100, tentativi: 3})).j.duello;
  assert.equal(fine.vincitore, y.nick);
  const vista = (await api(a, x, 'duello-stato', {codice: d2.codice})).j.duello;
  assert.equal(vista.vincitore, y.nick);
  // niente premi né percorso salvati per gli ospiti (dvis: solo gli enigmi già usciti, per non ripeterli)
  const chiavi = [...(await st.list()).keys()];
  assert.equal(chiavi.filter(k => /osp_/.test(k) && !/^(rivali:ultimo|dvis):/.test(k)).length, 0, chiavi.filter(k => /osp_/.test(k)).join(','));
});

test('un ospite e un giocatore registrato: col codice la partita diventa amichevole, nessun rating', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const g = await a.giocatore('Registrato');
  const o = await ospite(a);
  const id = percorsi.classificata[0];
  const c = await api(a, g, 'duello-crea', {enigma: id});
  assert.equal(c.status, 200, JSON.stringify(c.j));
  const entra = await api(a, o, 'duello-entra', {codice: c.j.duello.codice});
  assert.equal(entra.status, 200, JSON.stringify(entra.j));
  const d = await st.get('dl:' + c.j.duello.codice);
  assert.equal(d.amichevole, true);
  const e = enigmi.get(d.enigma);
  const prima = await st.get('de:' + d.a.id);
  await api(a, g, 'duello-mossa', {codice: d.codice, risolta: true, parola: e.parola, best: 100, tentativi: 2});
  assert.equal(await st.get('de:' + d.a.id), prima, 'il rating non cambia');
});

test('un ospite può creare un duello col codice e un altro ospite entra', async () => {
  const a = crea();
  const x = await ospite(a), y = await ospite(a);
  const c = await api(a, x, 'duello-crea', {enigma: percorsi.classica[0]});
  assert.equal(c.status, 200);
  const e = await api(a, y, 'duello-entra', {codice: c.j.duello.codice});
  assert.equal(e.status, 200, JSON.stringify(e.j));
  assert.equal(e.j.duello.avversario.nick, x.nick);
});

test('un ospite non può usare le altre rotte (classificata, inviti, tornei, profilo)', async () => {
  const a = crea();
  const o = await ospite(a);
  for (const rotta of ['duello-cerca', 'duello-invita', 'torneo-crea', 'io', 'partita-esito', 'amici', 'club-stanza', 'torneo-unisciti']) {
    const r = await api(a, o, rotta, {});
    assert.equal(r.status, 403, rotta);
    assert.equal(r.j.serveAccount, true, rotta);
  }
});

test('stesso token: stessa identità; interruttore spento: niente ospiti', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const o = await ospite(a);
  const di = await a.chiama('/api/acc/ospite', {token: o.token, corpo: {}});
  assert.equal(di.j.nick, o.nick);
  assert.equal(di.j.token, o.token);
  await st.put('cfg:ospiti-online:v1', {version: 1, attivo: false});
  const no = await a.chiama('/api/acc/ospite', {corpo: {lingua: 'en'}});
  assert.equal(no.status, 403);
  assert.equal(no.j.spento, true);
  const r = await api(a, o, 'duello-classica-cerca', {enigma: percorsi.classica[0]});
  assert.equal(r.status, 403);
});

test('limite: al massimo 20 identità nuove all’ora dallo stesso indirizzo', async () => {
  const a = crea();
  let ultimo;
  for (let i = 0; i < 21; i++) ultimo = await a.chiama('/api/acc/ospite', {corpo: {}, intestazioni: {'cf-connecting-ip': '10.9.9.9'}});
  assert.equal(ultimo.status, 429);
});

test('la voce dell’interruttore è nel pannello', async () => {
  const {INTERRUTTORI} = await import('../eco/interruttori.js');
  const v = INTERRUTTORI.find(x => x.id === 'ospiti-online');
  assert.equal(v.chiave, 'cfg:ospiti-online:v1');
  assert.equal(v.predefinito, true);
});

test('Stanze col codice: un ospite crea una battaglia, altri due ospiti entrano, si gioca senza statistiche salvate', async () => {
  const a = crea(), st = a.U.ctx.storage;
  const [x, y, z] = [await ospite(a), await ospite(a), await ospite(a)];
  const enigmi = percorsi.classica.slice(0, 5);
  const c = await api(a, x, 'stanza-crea', {modo: 'battaglia', enigmi});
  assert.equal(c.status, 200, JSON.stringify(c.j));
  const codice = c.j.stanza.codice;
  for (const o of [y, z]) assert.equal((await api(a, o, 'stanza-entra', {codice})).status, 200);
  const av = await api(a, x, 'stanza-avvia', {codice});
  assert.equal(av.status, 200, JSON.stringify(av.j));
  const sa = await st.get('sa:' + codice);
  assert.equal(sa.giocatori.filter(g => g.id.startsWith('osp_')).length, 3);
  const m = await api(a, y, 'stanza-mossa', {codice, best: 40});
  assert.equal(m.status, 200, JSON.stringify(m.j));
  const chiavi = [...(await st.list()).keys()].filter(k => /osp_/.test(k) && !k.startsWith('rivali:ultimo:'));
  assert.deepEqual(chiavi, []);
});

test('Stanze: un ospite può entrare nella stanza di un account', async () => {
  const a = crea();
  const g = await a.giocatore('Padrone');
  const o = await ospite(a);
  const c = await api(a, g, 'stanza-crea', {modo: '2v2', enigmi: percorsi.classica.slice(0, 3)});
  const e = await api(a, o, 'stanza-entra', {codice: c.j.stanza.codice});
  assert.equal(e.status, 200, JSON.stringify(e.j));
  assert.ok(e.j.stanza.giocatori.some(x => x.nick === o.nick));
});

for (const modo of ['2v2', 'battaglia']) {
  test(modo + ': soluzione duplicata, resa tardiva e mosse fuori tempo non passano al round successivo', async t => {
    let ora = Date.now();
    t.mock.method(Date, 'now', () => ora);
    const a = crea();
    const giocatori = [];
    for (let i = 0; i < (modo === '2v2' ? 4 : 3); i++) {
      giocatori.push(await ospite(a, '10.0.0.' + (i + 1)));
    }
    const ids = percorsi.classica.slice(0, modo === '2v2' ? 3 : 5);
    const host = giocatori[0];
    const c = await api(a, host, 'stanza-crea', {modo, enigmi: ids});
    const {codice} = c.j.stanza;
    for (const g of giocatori.slice(1)) await api(a, g, 'stanza-entra', {codice});
    await api(a, host, 'stanza-avvia', {codice});
    const mossa = async (g, dati) => {
      const r = await api(a, g, 'stanza-mossa', {codice, ...dati});
      assert.equal(r.status, 200);
      return r.j.stanza;
    };
    const risposta = {round: 0, enigma: ids[0], risolta: true, best: 100, parola: enigmi.get(ids[0]).parola};
    assert.equal((await mossa(host, risposta)).giocatori[0].best, 0);
    ora += 4000;
    for (const g of giocatori) await mossa(g, risposta);
    const ultimo = giocatori.at(-1);
    const pulita = stanza => {
      assert.equal(stanza.round, 1);
      assert.equal(stanza.esiti.length, 1);
      assert.ok(stanza.giocatori.every(g => g.best === 0 && !g.risolta));
    };
    pulita(await mossa(ultimo, risposta));
    ora += 7000;
    pulita(await mossa(ultimo, risposta));
    pulita(await mossa(host, {...risposta, round: 1}));
    for (const g of giocatori) pulita(await mossa(g, {round: 0, enigma: ids[0], arreso: true, best: 90}));
    const seconda = await mossa(host, {round: 1, enigma: ids[1], best: 42});
    assert.equal(seconda.giocatori[0].best, 42);
  });
}
