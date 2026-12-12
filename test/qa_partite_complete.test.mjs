import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import {enigmi, formeIn, inLingua, internazionale, LINGUE_GIOCO, percorsi, rispostaEsatta} from '../eco/percorsi.js';
import {crea} from './ambiente.mjs';

const leggi = (p) => readFileSync(new URL('../' + p, import.meta.url), 'utf8');
const catalogo = [...enigmi.values()].filter(internazionale);
const candela = catalogo.find((enigma) => enigma.parola === 'candela');
const chiaviSvela = ['faro', 'mongolfiera', 'bussola', 'vulcano', 'pinguino'];
const illustrazioni = leggi('apps/gioco/lib/schermate/avventura.dart').split('const immaginiSvela = {')[1].split('};')[0];
const svela = leggi('apps/gioco/lib/servizi/svela_dati.dart');
const lampo = leggi('apps/gioco/lib/schermate/modalita.dart');
const corvo = JSON.parse(leggi('eco/saghe/eredita-del-corvo.json')).episodi[0].lingue;
const paroleErrate = 'zzzzqqqq';
const acc = (a, utente, rotta, corpo) => a.chiama('/api/acc/' + rotta, {token: utente.token, corpo});
const nomeLingua = (l) => l === 'pt' ? 'pt-BR' : l;

function rispostaSvela(chiave, lingua) {
  const variante = svela.split(`  '${chiave}': {\n`)[1]?.split('\n  },')[0] ?? '';
  return new RegExp(`^    '${lingua}': \\('([^']+)'`, 'm').exec(variante)?.[1]?.toLowerCase();
}

function traduttore(lingua) {
  const frasi = lingua === 'it' ? {} : JSON.parse(leggi(`apps/gioco/assets/lingue/${lingua}.json`));
  // Queste due espressioni sono anche portoghese brasiliano valido.
  const condivise = lingua === 'pt' ? new Set(['Telepatia', 'Era «{parola}»! +{bonus}']) : new Set();
  return (chiave, valori = {}) => {
    const testo = lingua === 'it' ? chiave : frasi[chiave];
    assert.ok(testo?.trim(), `${lingua}: manca ${chiave}`);
    if (lingua !== 'it' && !condivise.has(chiave)) assert.notEqual(testo, chiave, `${lingua}: ${chiave} ricade in italiano`);
    return testo.replace(/\{(\w+)\}/g, (_, key) => {
      assert.ok(Object.hasOwn(valori, key), `${lingua}: segnaposto ${key}`);
      return valori[key];
    });
  };
}

function risolvi(enigma, lingua) {
  const vista = inLingua(enigma, lingua);
  const forme = formeIn(enigma, lingua);
  const attesa = lingua === 'it' ? enigma.indizi : enigma.lingue[lingua].indizi;
  assert.deepEqual(vista.indizi, attesa);
  assert.ok(vista.indizi.every((s) => s.trim()));
  assert.equal(rispostaEsatta(forme, paroleErrate, lingua), false);
  assert.ok(rispostaEsatta(forme, vista.parola, lingua));
  return vista;
}

async function premi(a, utente, voce, monete, i = 0) {
  const r = await acc(a, utente, 'movimento', {voce, monete, chiave: `sessione-${voce}-${i}`});
  assert.equal(r.status, 200);
  assert.equal(r.j.ok, true);
  assert.ok(Number.isInteger(r.j.monete) && r.j.monete >= 0);
  return r.j.monete;
}

async function profilo(a) {
  await a.U.ctx.storage.put('cfg:eco', {scritture: true});
  return a.giocatore('qa_giocatore');
}

for (const lingua of LINGUE_GIOCO) {
  const nome = nomeLingua(lingua);
  const tr = traduttore(lingua);
  const parolaIgnorata = (chiave, parametro) => assert.ok(tr(chiave, {[parametro]: paroleErrate}).includes(paroleErrate));

  test(`${nome} · Classica: coda, errore, tentativo e vittoria reale via API`, async (t) => {
    const a = crea();
    const primo = await a.giocatore('qa_primo');
    const secondo = await a.giocatore('qa_secondo');
    const enigma = percorsi.classica.find(internazionale);
    const attesa = await acc(a, primo, 'duello-classica-cerca', {enigma, lingua});
    assert.equal(attesa.status, 200);
    const codice = attesa.j.duello.codice;
    const presto = await acc(a, primo, 'duello-mossa', {codice, lingua, risolta: false, parola: paroleErrate});
    assert.equal(presto.status, 409);
    assert.ok(presto.j.errore.trim());
    if (lingua !== 'it' && presto.j.errore === 'In attesa del secondo giocatore.') {
      t.diagnostic('Errore HTTP 409 in italiano prima dell’ingresso del secondo giocatore.');
    }

    const st = a.U.ctx.storage;
    const stanza = await st.get('dl:' + codice);
    await st.put('dl:' + codice, {...stanza, t: stanza.t - 1000});
    const coppia = await acc(a, secondo, 'duello-classica-cerca', {enigma, lingua});
    assert.equal(coppia.status, 200);
    assert.equal(coppia.j.duello.codice, codice);
    const vista = risolvi(enigmi.get(coppia.j.duello.enigma), lingua);
    const mossa = (parola, risolta) => acc(a, secondo, 'duello-mossa', {codice, parola, risolta, lingua});
    const tentativo = await mossa(paroleErrate, false);
    assert.equal(tentativo.status, 200);
    assert.equal(tentativo.j.duello.vincitore, '');
    const esito = await mossa(vista.parola, true);
    assert.equal(esito.status, 200);
    assert.equal(esito.j.duello.vincitore, secondo.nick);
    assert.ok(tr('Questa parola manca dal dizionario. Provane un’altra.'));
    assert.ok(tr('La parola è «{parola}».', {parola: vista.parola}).includes(vista.parola));
  });

  test(`${nome} · Daily: enigma, indizi, archivio e classifica reale`, async (t) => {
    const a = crea();
    const scheda = {
      ...candela, id: 'aehtra-1', stato: 'ok', creato: '2026-11-01T00:00:00Z', spiegazioni: [],
      lingue: {it: {accettate: [candela.parola], indizi: candela.indizi}, ...candela.lingue},
    };
    await a.R.ctx.storage.put('q:000000001', scheda);
    const r = await a.chiama('/api/daily?lingua=' + nome);
    assert.equal(r.status, 200);
    assert.equal(r.j.enigma.id, scheda.id);
    const vista = risolvi(r.j.enigma, lingua);
    const tema = tr('\nQuesta settimana: {temaDaily}.', {temaDaily: r.j.temaSettimana.nome});
    if (lingua !== 'it' && /settimana/i.test(tema)) t.diagnostic('Il nome italiano del tema resta nella frase tradotta del Daily.');
    const corpo = {dispositivo: 'prova-1234', enigma: scheda.id, risolta: true, indizi: 3, tentativi: 2, secondi: 32};
    const {status, j} = await a.chiama('/api/daily/esito', {corpo});
    assert.equal(status, 200);
    assert.equal(j.sospetto, '');
    assert.equal(j.posizione, 1);
    assert.equal(j.su, 1);
    const ripetuta = await a.chiama('/api/daily/esito', {corpo});
    assert.equal(ripetuta.j.ripetuta, true);
    assert.equal(ripetuta.j.su, 1);
    const archivio = await a.chiama('/api/daily/archivio');
    assert.deepEqual(archivio.j.giorni, []);
    assert.ok(tr('Questa parola manca dal dizionario. Provane un’altra.'));
    assert.ok(tr('La parola è «{parola}».', {parola: vista.parola}).includes(vista.parola));
  });

  test(`${nome} · Lampo: cinque enigmi, fine sessione e accrediti server`, async (t) => {
    const a = crea();
    const giocatore = await profilo(a);
    if (lingua !== 'it' && lampo.includes("titolo: 'LAMPO · ")) t.diagnostic('Il titolo in partita su main è LAMPO in tutte le lingue.');
    let punti = 0, monete = 0;
    for (const [i, enigma] of catalogo.slice(0, 5).entries()) {
      const {parola} = risolvi(enigma, lingua);
      assert.ok(tr('Questa parola manca dal dizionario. Provane un’altra.'));
      assert.ok(tr('La parola è «{parola}».', {parola}).includes(parola));
      const bonus = Math.floor((90 - 25) / 3) + i * 2; // cinque soluzioni consecutive entro il limite
      punti += 10 + bonus;
      assert.equal(await premi(a, giocatore, 'lampo', bonus, i), bonus);
      monete += bonus;
    }
    assert.equal(punti, 175);
    assert.ok(tr('Sessione finita'));
    assert.match(tr('{trovate} trovate su {giocate}{testo}', {trovate: 5, giocate: 5, testo: ''}), /5.*5/);
    assert.equal((await acc(a, giocatore, 'economia')).j.saldo.monete, monete);
  });

  test(`${nome} · Svela: cinque immagini, soluzioni e premio server`, async (t) => {
    const a = crea();
    const giocatore = await profilo(a);
    const file = lingua === 'it' ? 'apps/gioco/assets/dati/vocabolario.txt' : `data/motore/${lingua}/vocabolario.txt`;
    const vocabolario = new Set(leggi(file).split(/\r?\n/));
    const immagini = [...illustrazioni.matchAll(/^  '([^']+)': '([^']+)',/gm)];
    const escluse = immagini.filter(([, chiave]) => {
      const parola = rispostaSvela(chiave, lingua);
      assert.ok(parola, `immagine senza risposta tradotta: ${chiave} ${lingua}`);
      return !vocabolario.has(parola);
    });
    t.diagnostic(`Vocabolario distribuito: ${immagini.length - escluse.length}/${immagini.length} immagini con risposta presente.`);
    let punti = 0;
    for (const chiave of chiaviSvela) {
      const asset = immagini.find(([, nome]) => nome === chiave)?.[2];
      assert.ok(asset && readFileSync(new URL('../apps/gioco/' + asset, import.meta.url)).length > 0);
      const parola = rispostaSvela(chiave, lingua);
      assert.ok(vocabolario.has(parola), `${chiave} ${lingua}`);
      assert.ok(rispostaEsatta([parola], parola, lingua));
      assert.equal(rispostaEsatta([parola], paroleErrate, lingua), false);
      parolaIgnorata('Non conosco «{w}»', 'w');
      const bonus = 20 + (36 - 3) * 3 + 20; // soluzione al primo tentativo, tre riquadri iniziali
      punti += bonus;
      assert.ok(tr('Era «{parola}»! +{bonus}', {parola, bonus}).includes(parola));
    }
    assert.equal(punti, 695);
    const monete = Math.min(60, Math.floor(punti / 10));
    assert.equal(await premi(a, giocatore, 'minigioco', monete), monete);
    assert.match(tr('{n} punti', {n: punti}), /695/);
  });

  test(`${nome} · Detective: caso del server, sei capitoli, verdetto e premio`, async (t) => {
    const a = crea();
    const giocatore = await profilo(a);
    const caso = {id: 'caso-1', stato: 'ok', ...corvo.it, lingue: corvo};
    await a.R.ctx.storage.put('gc:0000001', caso);
    const r = await a.chiama('/api/casi?lingua=' + nome);
    assert.equal(r.status, 200);
    const libro = r.j.casi.find(({id}) => id === caso.id);
    assert.equal(libro.lingua, lingua);
    assert.equal(libro.linguaTesto, undefined);
    assert.equal(libro.titolo, corvo[lingua].titolo);
    let indizi = 0;
    assert.equal(libro.capitoli.length, 6);
    for (const [i, capitolo] of libro.capitoli.entries()) {
      const atteso = corvo[lingua].capitoli[i];
      assert.equal(capitolo.parola, atteso.parola.toLowerCase());
      assert.equal(capitolo.aiuto, atteso.aiuto);
      assert.deepEqual(capitolo.indizi, atteso.indizi);
      assert.ok(rispostaEsatta([capitolo.parola], atteso.parola, lingua));
      parolaIgnorata("Non conosco «{t}»: prova un'altra parola", 't');
      indizi += capitolo.indizi.length;
    }
    assert.ok(libro.sospettati.some(({nome}) => nome === libro.colpevole));
    assert.equal(libro.movente, corvo[lingua].movente);
    assert.ok(tr('Caso risolto!'));
    assert.ok(tr('Movente: {movente}', {movente: libro.movente}).includes(libro.movente));
    const premio = libro.capitoli.length * 4 + indizi * 2 + 20 + 10;
    assert.equal(await premi(a, giocatore, 'detective', premio), premio);
    if (!['it', 'en'].includes(lingua)) {
      await a.R.ctx.storage.put('gc:0000001', {...caso, lingue: {en: corvo.en}});
      const fallback = (await a.chiama('/api/casi?lingua=' + nome)).j.casi.find(({id}) => id === caso.id);
      assert.equal(fallback.linguaTesto, 'en');
      t.diagnostic('Una scheda con il solo inglese come traduzione ritorna correttamente il ripiego en dichiarato.');
    }
  });

  test(`${nome} · Party Rapido: tre round, podio e premio server`, async () => {
    const a = crea();
    const giocatore = await profilo(a);
    const round = ['Classica', 'Telepatia', 'Gran finale'];
    const punteggi = [0, 0];
    for (const [i, titolo] of round.entries()) {
      const enigma = catalogo[i];
      assert.ok(tr(titolo === 'Classica' ? 'ROUND {numero} DI {totale}' : titolo, {numero: i + 1, totale: round.length}));
      parolaIgnorata('Non conosco «{parola}»', 'parola');
      const {parola} = risolvi(enigma, lingua);
      if (titolo === 'Telepatia') {
        assert.ok(rispostaEsatta([parola], parola, lingua)); // i due partecipanti danno la stessa parola
        punteggi[0] += 150;
        punteggi[1] += 150;
      } else {
        const finale = i === round.length - 1;
        punteggi[finale ? 0 : 1] += finale ? 520 : 110; // affinità piena e bonus del round
        assert.ok(tr('{nome} ha trovato «{parola}»! +{finale}', {nome: 'QA', parola, finale: finale ? 300 : 100}).includes(parola));
      }
    }
    assert.deepEqual(punteggi, [670, 260]);
    assert.ok(tr('Fine serata (+30 monete)').includes('30'));
    assert.equal(await premi(a, giocatore, 'party-fine', 30), 30);
  });
}
