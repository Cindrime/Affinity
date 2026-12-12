import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import {enigmi, inLingua, internazionale, LINGUE_GIOCO, percorsi, rispostaEsatta} from '../eco/percorsi.js';
import {crea} from './ambiente.mjs';

const leggi = (percorso) => readFileSync(new URL('../' + percorso, import.meta.url), 'utf8');
const catalogo = JSON.parse(leggi('apps/gioco/assets/dati/enigmi.json'));
const casi = JSON.parse(leggi('contenuti/casi-lingue.json'));
const testoSvela = leggi('apps/gioco/lib/servizi/svela_dati.dart').split("  'alchimista':")[0];
const paroleSvela = {it: 'albero', en: 'tree', es: 'árbol', pt: 'árvore', fr: 'arbre', de: 'Baum'};
const pubblico = [...enigmi.values()].filter(internazionale);
const candela = pubblico.find((enigma) => enigma.parola === 'candela');
const partenza = {
  id: 'aehtra-1', parola: candela.parola, indizi: candela.indizi, stato: 'ok',
  difficolta: 'normal', creato: '2026-11-01T00:00:00Z', spiegazioni: [],
  lingue: {it: {accettate: [candela.parola], indizi: candela.indizi}, ...candela.lingue},
};

function verificaEnigma(enigma, lingua) {
  const vista = inLingua(enigma, lingua);
  const attesa = lingua === 'it' ? {accettate: [enigma.parola], indizi: enigma.indizi} : enigma.lingue[lingua];
  assert.equal(vista.parola, attesa.accettate[0].toLowerCase());
  assert.deepEqual(vista.indizi, attesa.indizi);
  assert.ok(vista.indizi.length >= 5 && vista.indizi.every((s) => typeof s === 'string' && s.trim()));
  const forme = [vista.parola, ...(vista.forme ?? [])];
  assert.ok(rispostaEsatta(forme, vista.parola, lingua));
  assert.equal(rispostaEsatta(forme, '', lingua), false);
}

for (const lingua of LINGUE_GIOCO) {
  test(`${lingua}: Classica, Lampo e Party usano parole e indizi del catalogo localizzato`, () => {
    const classica = percorsi.classica.map((id) => enigmi.get(id));
    for (const enigma of new Set([...classica, ...pubblico])) verificaEnigma(enigma, lingua);
  });

  test(`${lingua}: il server Classica accetta la soluzione localizzata`, async () => {
    const ambiente = crea();
    const id = percorsi.classica.find(internazionale);
    const enigma = enigmi.get(id);
    const primo = await ambiente.giocatore('primo');
    const secondo = await ambiente.giocatore('secondo');
    const cerca = (utente, lingua) => ambiente.chiama('/api/acc/duello-classica-cerca', {
      token: utente.token, corpo: {enigma: id, lingua},
    });
    const attesa = await cerca(primo, 'it');
    assert.equal(attesa.status, 200);
    const codice = attesa.j.duello.codice;
    const st = ambiente.U.ctx.storage;
    const partita = await st.get('dl:' + codice);
    await st.put('dl:' + codice, {...partita, t: partita.t - 1000});
    const coppia = await cerca(secondo, lingua);
    assert.equal(coppia.status, 200);
    assert.equal(coppia.j.duello.codice, codice);
    assert.equal(coppia.j.duello.enigma, id);
    const parola = inLingua(enigma, lingua).parola;
    const mossa = await ambiente.chiama('/api/acc/duello-mossa', {
      token: secondo.token, corpo: {codice, risolta: true, parola, lingua},
    });
    assert.equal(mossa.status, 200);
    assert.equal(mossa.j.duello.vincitore, secondo.nick);
  });

  test(`${lingua}: Daily pubblico e ripiego dal catalogo`, async () => {
    const ambiente = crea();
    await ambiente.R.ctx.storage.put('q:000000001', partenza);
    const {status, j} = await ambiente.chiama('/api/daily?lingua=' + lingua);
    assert.equal(status, 200);
    assert.equal(j.enigma.id, partenza.id);
    verificaEnigma(j.enigma, lingua);
    for (const id of catalogo.daily) verificaEnigma(enigmi.get(id), lingua);
  });

  test(`${lingua}: Detective espone la lingua effettiva del caso`, async () => {
    const ambiente = crea();
    const inglese = casi.find((caso) => caso.lingua === 'en');
    const italiano = {
      ...inglese, id: 'caso-1', titolo: inglese.originale, stato: 'ok', lingua: 'it',
      capitoli: inglese.capitoli.map((capitolo) => ({
        ...capitolo, testo: 'Nel salone c’è una ___.', parola: 'candela',
      })),
    };
    ambiente.env.ASSETS = {fetch: async () => Response.json([inglese])};
    await ambiente.R.ctx.storage.put('gc:0000001', italiano);
    const richiesta = lingua === 'pt' ? 'pt-BR' : lingua;
    const {status, j} = await ambiente.chiama('/api/casi?lingua=' + richiesta);
    assert.equal(status, 200);
    assert.equal(j.casi.length, 1);
    const [caso] = j.casi;
    const atteso = lingua === 'it' ? italiano : inglese;
    assert.equal(caso.lingua, lingua);
    assert.equal(caso.linguaTesto, ['it', 'en'].includes(lingua) ? undefined : 'en');
    assert.equal(caso.titolo, atteso.titolo);
    assert.deepEqual(caso.capitoli.map(({parola}) => parola), atteso.capitoli.map(({parola}) => parola));
    assert.deepEqual(caso.capitoli.map(({indizi}) => indizi), atteso.capitoli.map(({indizi}) => indizi));
  });

  test(`${lingua}: risposte di Svela e messaggi delle modalità negli asset dell’app`, () => {
    assert.ok(testoSvela.includes(`'${lingua}': ('${paroleSvela[lingua]}', [`));
    const chiavi = [
      'Classica', 'Daily', 'Lampo', 'Prossimo enigma', 'Vedi il risultato', 'Svela', 'Detective', 'Party',
      'Percentuali non disponibili. Riprova tra poco.', 'Non conosco «{w}»',
      'Non puoi dire la parola!', 'Questo caso non si apre: riprova più tardi.',
    ];
    if (lingua === 'it') return; // il catalogo dell’interfaccia usa le chiavi italiane come sorgente
    const testi = JSON.parse(leggi(`apps/gioco/assets/lingue/${lingua}.json`));
    for (const chiave of chiavi) {
      assert.ok(testi[chiave]?.trim(), chiave);
      assert.deepEqual(testi[chiave].match(/\{\w+\}/g), chiave.match(/\{\w+\}/g));
    }
    assert.notEqual(testi.Lampo, 'Lampo');
  });
}

test('Lampo usa il titolo localizzato anche dentro la partita a tempo', () => {
  const sorgente = leggi('apps/gioco/lib/schermate/modalita.dart');
  assert.ok(sorgente.includes("titolo: '${tr('Lampo').toUpperCase()} · "));
});

for (const [descrizione, sporca] of [
  ['una risposta fatta di spazi', (l) => { l.accettate = [' ']; }],
  ['una risposta non testuale', (l) => { l.accettate = [42]; }],
  ['un indizio vuoto', (l) => { l.indizi[4] = ''; }],
  ['un indizio non testuale', (l) => { l.indizi[4] = null; }],
]) {
  test(`Daily e archivio escludono un enigma con ${descrizione}`, async () => {
    const ambiente = crea();
    const danneggiato = structuredClone(partenza);
    sporca(danneggiato.lingue.pt);
    const st = ambiente.R.ctx.storage;
    await st.put('q:000000001', danneggiato);
    const oggi = (await ambiente.chiama('/api/daily')).j;
    assert.equal(oggi.enigma, null);
    const ieri = new Date(Date.parse(oggi.giorno + 'T12:00:00Z') - 86400000).toISOString().slice(0, 10);
    await st.put('dy:' + ieri, partenza.id);
    assert.deepEqual((await ambiente.chiama('/api/daily/archivio')).j.giorni, []);
  });
}
