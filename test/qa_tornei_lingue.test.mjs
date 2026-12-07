// QA 7/12/2026: tornei pubblici con giocatori di 6 lingue, giocati come veri giocatori sul Worker in memoria.
// Indizi, risposta e caldo/freddo nella lingua di ciascuno; monete conservate (quote = premi + trattenuta).
import test from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';
import { enigmi, percorsi, inLingua, soluzioneClassica } from '../eco/percorsi.js';
import { percentualeLingua } from '../eco/motore_lingue.js';
import { percentualeTorneo } from '../eco/affinita.js';
import { LINGUE, api, assets, accendi, saldo, movimenti } from './qa_aiuti.mjs';

// enigmi del catalogo (già tradotti) messi nella Raccolta come enigmi riservati ai tornei
const tradotti = percorsi.classificata.map((id) => enigmi.get(id)).filter((e) => !soluzioneClassica(e) && e.lingue && !e.parola.includes(' '));
async function riserva(a, lista, extra = {}) {
  const st = a.R.ctx.storage; let n = (await st.get('qN')) || 0; const ids = [];
  for (const e of lista) {
    const id = 'aehtra-' + (++n);
    await st.put('q:' + String(n).padStart(9, '0'), { id, parola: e.parola, forme: e.forme || [], indizi: e.indizi.slice(0, 5), difficolta: 'normal', stato: 'ok', ...(e.lingue ? { lingue: e.lingue } : {}), ...extra });
    await st.put('ris:' + id, { dest: 'tornei' });
    ids.push(id);
  }
  await st.put('qN', n);
  return ids;
}
const iscrivi = async (a, g, t) => {
  const p = await api(a, g, 'torneo-preventivo-iscrizione', { id: t.id });
  assert.equal(p.status, 200, JSON.stringify(p.j));
  return api(a, g, 'torneo-unisciti', { id: t.id, preventivo: p.j.nonce });
};
async function torneoPubblico(a, nome, { formato = 'punteggio', capienza = 8 } = {}) {
  const creatore = await a.giocatore(nome + 'crea', { monete: 1000, saldoServer: true });
  const pr = await api(a, creatore, 'torneo-preventivo', { formato, visibilita: 'pubblico', capienza });
  const c = await api(a, creatore, 'torneo-crea', { preventivo: pr.j.nonce });
  assert.equal(c.status, 200, JSON.stringify(c.j));
  return { creatore, t: c.j.torneo, pr: pr.j };
}

test('torneo a punteggio con sei lingue: indizi, caldo/freddo e soluzione nella lingua di ciascuno; monete conservate', async () => {
  const a = crea(); assets(a); await accendi(a);
  await riserva(a, tradotti.slice(0, 5));
  const { t, creatore } = await torneoPubblico(a, 'qat');
  const g = [];
  for (let i = 0; i < 8; i++) g.push(await a.giocatore('qat' + i, { monete: 300, saldoServer: true }));
  for (const x of g) assert.equal((await iscrivi(a, x, t)).status, 200);
  const st = a.U.ctx.storage, tr = await st.get('tr:' + t.id);
  assert.equal(tr.stato, 'in_corso');
  for (let i = 0; i < 8; i++) {
    const lg = LINGUE[i % 6], u = g[i];
    const mossa = (corpo) => api(a, u, 'torneo-mossa', { id: t.id, indice: 0, lingua: lg, ...corpo });
    assert.equal((await mossa({ azione: 'apri' })).status, 200);
    const e = tr.enigmi[0], v = inLingua(e, lg);
    const vista = (await api(a, u, 'torneo-stato', { id: t.id, lingua: lg })).j.torneo;
    assert.equal(vista.mio.enigmi[0].indizi[0], v.indizi[0], lg + ': primo indizio nella sua lingua');
    assert.ok(!JSON.stringify(vista).includes('"' + v.parola + '"'), lg + ': soluzione nascosta');
    a.orologio.ora += 8000;
    // un tentativo vicino: il primo indizio della sua lingua (una parola)
    const prova = v.indizi.find((x) => !x.includes(' ') && x.toLowerCase() !== v.parola) || 'casa';
    const r = (await mossa({ parola: prova })).j;
    assert.equal(r.giusta, false);
    const atteso = lg === 'it' ? await percentualeTorneo(a.env, e.parola, prova.toLowerCase()) : await percentualeLingua(a.env, lg, v.parola, prova);
    assert.equal(r.percentuale, atteso, `${lg}: caldo/freddo dal motore giusto (${prova})`);
    // la soluzione di un'altra lingua (se diversa) non vale
    const altra = LINGUE.map((l) => inLingua(e, l).parola).find((p) => p.normalize('NFD').replace(/[̀-ͯ]/g, '') !== v.parola.normalize('NFD').replace(/[̀-ͯ]/g, '') && !v.forme?.includes(p));
    if (altra && lg !== 'it' ? true : altra) assert.equal((await mossa({ parola: altra })).j.giusta, false, `${lg}: «${altra}» non vale`);
    if (i < 6) {
      assert.equal((await mossa({ parola: v.parola.toUpperCase() })).j.giusta, true, `${lg}: «${v.parola}» vale`);
      const dopo = (await api(a, u, 'torneo-stato', { id: t.id, lingua: lg })).j.torneo;
      assert.equal(dopo.mio.enigmi[0].soluzione, v.parola, lg + ': soluzione mostrata nella sua lingua');
    }
    a.orologio.ora -= 8000;
  }
  // fine del torneo: premi esatti, una volta sola, monete conservate
  a.orologio.ora = Date.parse((await api(a, g[0], 'torneo-stato', { id: t.id })).j.torneo.fine) + 1000;
  const fine = (await api(a, g[0], 'torneo-risultato', { id: t.id })).j;
  assert.equal(fine.concluso, true);
  const premi = fine.risultato.classifica.reduce((s, x) => s + (x.premio || 0), 0);
  assert.equal(premi, fine.risultato.montepremi);
  assert.equal(8 * t.quota, fine.risultato.montepremi + fine.risultato.trattenuta);
  const prima = await Promise.all(g.map((x) => saldo(a, x)));
  await api(a, g[0], 'torneo-risultato', { id: t.id }); await api(a, g[1], 'tornei');
  assert.deepEqual(await Promise.all(g.map((x) => saldo(a, x))), prima, 'nessun premio ripetuto');
  const totale = prima.reduce((s, x) => s + x, 0);
  assert.equal(totale, 8 * 300 - 8 * t.quota + premi, 'nessuna moneta dal nulla');
  for (const u of [...g, creatore]) for (const mv of await movimenti(a, u)) assert.ok(mv.saldoDopo >= 0);
});

test('torneo a punteggio: chi cambia lingua a metà vede indizi e caldo/freddo nella lingua nuova', async () => {
  const a = crea(); assets(a); await accendi(a);
  await riserva(a, tradotti.slice(5, 10));
  const { t } = await torneoPubblico(a, 'qacl');
  const g = [];
  for (let i = 0; i < 8; i++) { g.push(await a.giocatore('qacl' + i, { monete: 300, saldoServer: true })); await iscrivi(a, g[i], t); }
  const u = g[0], e = (await a.U.ctx.storage.get('tr:' + t.id)).enigmi[0];
  await api(a, u, 'torneo-mossa', { id: t.id, indice: 0, azione: 'apri', lingua: 'it' });
  let v = (await api(a, u, 'torneo-stato', { id: t.id, lingua: 'it' })).j.torneo;
  assert.equal(v.mio.enigmi[0].indizi[0], e.indizi[0]);
  v = (await api(a, u, 'torneo-stato', { id: t.id, lingua: 'en' })).j.torneo;
  assert.equal(v.mio.enigmi[0].indizi[0], inLingua(e, 'en').indizi[0], 'indizi in inglese dopo il cambio');
  a.orologio.ora += 6000;
  // senza «lingua» nella mossa vale quella ricordata nel torneo (inglese)
  assert.equal((await api(a, u, 'torneo-mossa', { id: t.id, indice: 0, parola: inLingua(e, 'en').parola })).j.giusta, true);
});

test('torneo pubblico: gli enigmi che valgono in una lingua sola non finiscono tra quelli del torneo', async () => {
  const a = crea(); await accendi(a);
  // 5 internazionali e 20 solo italiani riservati ai tornei
  const buoni = new Set(await riserva(a, tradotti.slice(10, 15)));
  await riserva(a, tradotti.slice(15, 35).map((e) => ({ ...e, lingue: undefined })), { portata: 'it' });
  const { t } = await torneoPubblico(a, 'qapor');
  const tr = await a.U.ctx.storage.get('tr:' + t.id);
  const scelti = [...tr.enigmiRiserva, ...tr.enigmi].map((x) => x.id);
  assert.equal(scelti.length, 5);
  assert.deepEqual(scelti.filter((id) => !buoni.has(id)), [], 'solo enigmi internazionali');
});

test('torneo pubblico: chi non ha monete per crearlo non consuma gli enigmi riservati', async () => {
  const a = crea(); await accendi(a);
  await riserva(a, tradotti.slice(35, 40));
  const povero = await a.giocatore('qapovero', { monete: 0, saldoServer: true });
  for (let i = 0; i < 3; i++) {
    const pr = await api(a, povero, 'torneo-preventivo', { formato: 'punteggio', visibilita: 'pubblico', capienza: 8 });
    assert.equal((await api(a, povero, 'torneo-crea', { preventivo: pr.j.nonce })).status, 402);
  }
  assert.equal(await saldo(a, povero), 0);
  assert.equal((await a.R.ctx.storage.list({ prefix: 'tu:' })).size, 0, 'nessun enigma bruciato');
  // chi ha le monete lo crea ancora
  const { t } = await torneoPubblico(a, 'qaricco');
  assert.ok(t.id);
});

test('caldo/freddo nelle altre lingue anche scritto senza accenti (tastiera senza ñ, ã, è)', async () => {
  const a = crea(); assets(a);
  for (const [l, sol, conAccento, senza] of [['es', 'montaña', 'árbol', 'arbol'], ['pt', 'montanha', 'vulcão', 'vulcao'], ['fr', 'montagne', 'rivière', 'riviere'], ['de', 'berg', 'gebäude', 'gebaude']]) {
    const x = await percentualeLingua(a.env, l, sol, conAccento), y = await percentualeLingua(a.env, l, sol, senza);
    assert.ok(x != null, l + ' ' + conAccento);
    assert.equal(y, x, `${l}: «${senza}» come «${conAccento}»`);
  }
  // una parola che esiste già senza accento resta sé stessa (fr: «foret» non diventa «forêt»)
  const f1 = await percentualeLingua(a.env, 'fr', 'montagne', 'foret'), f2 = await percentualeLingua(a.env, 'fr', 'montagne', 'forêt');
  assert.ok(f1 != null && f2 != null && f1 !== f2);
});

test('torneo a eliminazione con sei lingue: ogni sfida nella lingua di ciascuno, monete conservate', async () => {
  const C = await import('../eco/config.js');
  const a = crea(); assets(a); await accendi(a);
  await riserva(a, tradotti.slice(40, 75));
  const { t } = await torneoPubblico(a, 'qael', { formato: 'eliminazione' });
  const g = [], lingua = {};
  for (let i = 0; i < 6; i++) { const u = await a.giocatore('qael' + i, { monete: 300, saldoServer: true }); g.push(u); lingua[u.id] = LINGUE[i]; assert.equal((await iscrivi(a, u, t)).status, 200); }
  a.orologio.ora += (C.ISCRIZIONI_ORE * 3600 + 10) * 1000;
  await api(a, g[0], 'tornei');
  const st = a.U.ctx.storage;
  let tr = await st.get('tr:' + t.id), giro = 0, controllate = 0, risposte = 0;
  assert.equal(tr.stato, 'in_corso');
  const mossa = (u, corpo) => api(a, u, 'torneo-mossa', { id: t.id, lingua: lingua[u.id], ...corpo });
  while (tr.stato === 'in_corso' && giro++ < 30) {
    for (const s of tr.tabellone.sfide.at(-1)) {
      if (s.vincitore || s.bye) continue;
      const ga = g.find((x) => x.id === s.a), gb = g.find((x) => x.id === s.b);
      for (const u of [ga, gb]) await mossa(u, { azione: 'pronto' });
      for (const u of [ga, gb]) await mossa(u, { azione: 'apri', mano: s.enigma });
      const e = tr.enigmi[s.enigma], la = lingua[ga.id], lb = lingua[gb.id];
      const vista = (await api(a, ga, 'torneo-stato', { id: t.id, lingua: la })).j.torneo;
      const mia = vista.tabellone.sfide.at(-1).find((x) => x.mia)?.mia;
      if (mia && mia.indizi.length) { assert.equal(mia.indizi[0], inLingua(tr.enigmi[mia.mano], la).indizi[0], la + ': indizi nella sua lingua'); controllate++; }
      // b prova la parola di a (se diversa): non vale per lui
      const pa = inLingua(e, la).parola, pb = inLingua(e, lb).parola;
      // (accenti a parte: «agua» e «água» sono la stessa risposta, e vale senza accenti)
      const senza = (x) => x.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
      if (senza(pa) !== senza(pb) && !inLingua(e, lb).forme.some((f) => senza(f) === senza(pa))) {
        const r = (await mossa(gb, { parola: pa, mano: s.enigma })).j;
        if (r.giusta !== undefined) assert.equal(r.giusta, false, `${lb}: «${pa}» non vale`);
      }
      a.orologio.ora += 5000;
      const r = (await mossa(ga, { parola: pa, mano: s.enigma })).j;
      if (r.giusta !== undefined) { assert.equal(r.giusta, true, `${la}: «${pa}» vale`); risposte++; }
    }
    a.orologio.ora += (C.SECONDI_ENIGMA + C.SECONDI_RICONNESSIONE + 1) * 1000;
    await a.U.alarm();
    tr = await st.get('tr:' + t.id);
  }
  assert.equal(tr.stato, 'concluso');
  assert.ok(controllate > 0 && risposte > 0, `sfide controllate: ${controllate}, risposte giuste: ${risposte}`);
  const premi = tr.risultato.classifica.reduce((s, x) => s + (x.premio || 0), 0);
  assert.equal(6 * t.quota, tr.risultato.montepremi + tr.risultato.trattenuta);
  const saldi = await Promise.all(g.map((x) => saldo(a, x)));
  assert.equal(saldi.reduce((s, x) => s + x, 0), 6 * 300 - 6 * t.quota + premi, 'nessuna moneta dal nulla');
  assert.ok(saldi.every((x) => x >= 0));
});
