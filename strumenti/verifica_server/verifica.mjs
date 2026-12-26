// Verifica dal vivo del server di Allusive (cindrime.eu) come lo usa l'app sul telefono.
// Solo letture sui dati dei giocatori. Le uniche scritture riguardano UN account di prova creato
// apposta (nick sentinella_xxxx), che a fine giro viene eliminato con la stessa rotta dell'app.
// Niente acquisti veri, niente partite in classifica, niente duelli con giocatori veri.
//   node strumenti/verifica_server/verifica.mjs            (BASE=https://cindrime.eu di default)
// Variabili facoltative: BASE, AFFINITY_TOKEN (pagina /api/admin/stato in sola lettura), QA_EMAIL.
import {appendFileSync, writeFileSync} from 'node:fs';
import {formeIn, inLingua, rispostaEsatta, LINGUE_GIOCO} from '../../eco/percorsi.js';

const BASE = (process.env.BASE || 'https://cindrime.eu').replace(/\/$/, '');
const RISERVA = 'https://affinity.sascau1607.workers.dev';
const UA = 'Allusive-verifica-server/1.0 (GitHub Actions)';
const risultati = [];
// La guida si chiama Mira (26/12/2026): il nome vecchio in una risposta qualsiasi del server viene segnalato.
// «Surrexi|Aethra» è la regola con cui l’app stessa sostituisce i nomi vecchi.
// Solo con la maiuscola: in minuscolo resta nei nomi tecnici (rotte, chiavi). «@Surrexi» è un nickname.
const NOME_VECCHIO = /(?<![\w@])(?:Surrexi|SURREXI)(?!\w|\|Aethra)/;
const conNomeVecchio = new Map();
const corto = (x, n = 220) => String(x ?? '').replace(/\s+/g, ' ').slice(0, n);

async function http(percorso, {metodo, corpo, token, base = BASE, testa = {}, attesa = 30000, binario = false, segui = false} = {}) {
  const url = percorso.startsWith('http') ? percorso : base + percorso;
  const h = {'user-agent': UA, ...testa};
  if (token) h.authorization = 'Bearer ' + token;
  if (corpo !== undefined) h['content-type'] = 'application/json';
  const t0 = Date.now();
  let ultimo;
  for (let prova = 0; prova < 2; prova++) {
    try {
      const r = await fetch(url, {method: metodo || (corpo === undefined ? 'GET' : 'POST'), headers: h,
        body: corpo === undefined ? undefined : JSON.stringify(corpo), signal: AbortSignal.timeout(attesa), redirect: segui ? 'follow' : 'manual'});
      const buf = Buffer.from(await r.arrayBuffer());
      const testo = binario ? '' : buf.toString('utf8');
      const vecchio = NOME_VECCHIO.exec(testo);
      if (vecchio) conNomeVecchio.set(url.split('?')[0], testo.slice(Math.max(0, vecchio.index - 60), vecchio.index + 60));
      let j = null;
      if (!binario) { try { j = JSON.parse(testo); } catch {} }
      return {status: r.status, j, testo, buf, ms: Date.now() - t0, h: r.headers, url: r.url, ritentato: prova > 0};
    } catch (e) { ultimo = e; }
  }
  throw new Error(`${percorso}: rete ${ultimo?.name || ''} ${corto(ultimo?.message, 120)}`);
}

async function prova(gruppo, nome, fn) {
  const t0 = Date.now();
  try {
    const dett = await fn();
    risultati.push({gruppo, nome, ok: true, dett: corto(dett, 300), ms: Date.now() - t0});
  } catch (e) {
    risultati.push({gruppo, nome, ok: false, dett: corto(e?.message || e, 500), ms: Date.now() - t0});
  }
}
function vero(cond, msg) { if (!cond) throw new Error(msg); }
function ok200(r, cosa) {
  vero(r.status === 200, `${cosa}: HTTP ${r.status} ${corto(r.testo, 200)}`);
  return r;
}
function json200(r, cosa) {
  ok200(r, cosa);
  vero(r.j && typeof r.j === 'object', `${cosa}: risposta non JSON: ${corto(r.testo, 150)}`);
  vero(r.j.errore == null, `${cosa}: errore «${r.j.errore}»`);
  return r.j;
}
const NOMI = {it: 'italiano', en: 'inglese', es: 'spagnolo', pt: 'portoghese', fr: 'francese', de: 'tedesco'};

// ---------------------------------------------------------------- 1. sito, pagine legali, link
await prova('Sito e link', 'Home cindrime.eu', async () => {
  const r = ok200(await http('/'), 'home');
  return `${r.buf.length} byte in ${r.ms} ms`;
});
for (const dominio of ['https://www.cindrime.eu', 'https://cindrime.it', 'https://www.cindrime.it', 'http://cindrime.eu']) {
  await prova('Sito e link', `Dominio ${dominio}`, async () => {
    const r = await http(dominio + '/legale/privacy.html', {segui: true});
    vero(r.status === 200, `HTTP ${r.status}`);
    // non blocca: l'app usa sempre https; si sistema con «Always Use HTTPS» di Cloudflare
    if (!r.url.startsWith('https://')) return `⚠️ AVVISO: resta su http (${r.url}): accendere «Always Use HTTPS» su Cloudflare`;
    return `→ ${r.url}`;
  });
}
await prova('Sito e link', 'Server di riserva (workers.dev) risponde', async () => {
  const r = json200(await http('/api/versione', {base: RISERVA}), 'riserva /api/versione');
  return JSON.stringify(r);
});
for (const l of LINGUE_GIOCO) {
  for (const tipo of ['privacy', 'termini', 'supporto']) {
    await prova('Pagine legali', `${tipo} in ${NOMI[l]}`, async () => {
      const p = l === 'it' ? `/legale/${tipo}.html` : `/legale/${l}/${tipo}.html`;
      // come il browser dell'app: segue il reindirizzamento (/x.html → /x) e deve arrivare a una pagina vera
      const r = ok200(await http(p, {segui: true}), p);
      vero(/text\/html/.test(r.h.get('content-type') || ''), `${p}: content-type ${r.h.get('content-type')}`);
      vero(r.testo.length > 1500, `${p}: pagina troppo corta (${r.testo.length})`);
      vero(/supporto@cindrime\.eu/.test(r.testo), `${p}: manca l'email supporto@cindrime.eu`);
      const lang = /<html[^>]*lang="([a-zA-Z-]+)"/.exec(r.testo)?.[1] || '?';
      vero(lang.slice(0, 2) === l, `${p}: lingua della pagina «${lang}» invece di ${l}`);
      vero(!/\{\{|TODO|DA COMPLETARE|XXX/i.test(r.testo), `${p}: segnaposto non compilati`);
      return `${r.testo.length} car., lang=${lang}, ${r.url.replace(BASE, '')}`;
    });
  }
}
await prova('Sito e link', 'Crediti (licenze) pubblicati', async () => {
  for (const p of ['/legale/crediti.html', '/CREDITI.txt']) {
    const r = await http(p);
    if (r.status === 200 && r.testo.length > 500) return `${p} ${r.testo.length} car.`;
  }
  throw new Error('nessuna pagina crediti pubblica (/legale/crediti.html o /CREDITI.txt)');
});
await prova('Sito e link', 'apple-app-site-association (link universali)', async () => {
  const r = await http('/.well-known/apple-app-site-association');
  vero(r.status === 200, `HTTP ${r.status}`);
  vero(r.j && r.j.applinks, `non è JSON applinks: ${corto(r.testo, 120)}`);
  return corto(JSON.stringify(r.j.applinks), 200);
});

// ---------------------------------------------------------------- 2. stato pubblico dell'app (avvio)
const pubbliche = ['/api/versione', '/api/versione-minima', '/api/aspetto', '/api/eventi', '/api/novita', '/api/stagioni',
  '/api/categorie', '/api/difficolta', '/api/frase-del-giorno', '/api/parola-settimana', '/api/modalita-settimana',
  '/api/caso-settimana', '/api/casi', '/api/diario', '/api/enigma-settimana', '/api/enigma-consigliato',
  '/api/consigli-caricamento', '/api/catalogo-modifiche', '/api/affinita/disponibilita', '/api/affinita/mira',
  '/api/affinita/archivio', '/api/daily/archivio', '/api/mappa', '/api/promemoria-ospite?partite=3'];
const pub = {};
for (const p of pubbliche) {
  await prova('Avvio app (rotte pubbliche)', p, async () => {
    const r = await http(p);
    pub[p] = r.j;
    json200(r, p);
    return `${r.ms} ms, ${r.buf.length} byte: ${corto(r.testo, 140)}`;
  });
}
await prova('Avvio app (rotte pubbliche)', 'Versione minima non blocca la 1.26.2 dello store', async () => {
  const j = pub['/api/versione-minima'];
  vero(j, 'versione-minima non letta');
  const testo = JSON.stringify(j);
  const nums = [...testo.matchAll(/"(?:minima|ios|versione|min)[^"]*"\s*:\s*"(\d+\.\d+\.\d+)(?:\+\d+)?"/g)].map(m => m[1]);
  const piuAlta = nums.find(v => v.split('.').map(Number).reduce((a, x) => a * 1000 + x, 0) > 1026002);
  vero(!piuAlta, `chiede una versione più nuova della 1.26.2: ${piuAlta} (${corto(testo)})`);
  return corto(testo);
});

// ---------------------------------------------------------------- 3. interruttori visti dai giocatori
await prova('Interruttori', 'Guadagni spento: niente pubblicità', async () => {
  const j = json200(await http('/api/pubblicita'), '/api/pubblicita');
  const t = JSON.stringify(j);
  vero(j.guadagni !== true && j.attivo !== true && j.attive !== true && j.interstiziali !== true && j.videoAttivi !== true,
    `la pubblicità risulta accesa: ${corto(t)}`);
  return corto(t);
});
await prova('Interruttori', 'Mira nascosta ai giocatori', async () => {
  const j = json200(await http('/api/surrexi-giocatori'), '/api/surrexi-giocatori');
  const t = JSON.stringify(j);
  const accese = Object.entries(j).filter(([k, v]) => v === true && /chat|monete|plus|attiv|visib|acces/i.test(k));
  vero(accese.length === 0, `voci accese: ${accese.map(([k]) => k).join(', ')} (${corto(t)})`);
  return corto(t);
});
await prova('Interruttori', 'Manifesto aspetto: funzioni spente', async () => {
  const j = pub['/api/aspetto'];
  vero(j, 'aspetto non letto');
  const f = j.funzioni || j.regole?.funzioni || {};
  const spente = Object.entries(f).filter(([, v]) => v === false).map(([k]) => k);
  return `funzioni spente: ${spente.join(', ') || 'nessuna'}`;
});

// ---------------------------------------------------------------- 4. Daily e motore per lingua
for (const l of LINGUE_GIOCO) {
  await prova('Daily', `Daily in ${NOMI[l]}`, async () => {
    const j = json200(await http('/api/daily?lingua=' + l), 'daily ' + l);
    vero(j.enigma && typeof j.enigma === 'object', 'nessun enigma');
    const v = inLingua(j.enigma, l);
    vero(v.parola && v.parola.trim(), 'parola vuota');
    vero(Array.isArray(v.indizi) && v.indizi.length >= 3 && v.indizi.every(s => String(s).trim()), `indizi non validi: ${JSON.stringify(v.indizi)}`);
    if (l !== 'it') {
      vero(j.enigma.lingue?.[l], `il Daily non ha la traduzione in ${l}: il giocatore lo vedrebbe in italiano`);
      const it = inLingua(j.enigma, 'it');
      vero(JSON.stringify(v.indizi) !== JSON.stringify(it.indizi), 'indizi uguali all’italiano');
    }
    vero(rispostaEsatta(formeIn(j.enigma, l), v.parola, l), 'la parola giusta non viene accettata');
    vero(!rispostaEsatta(formeIn(j.enigma, l), 'zzzqqq', l), 'una parola a caso viene accettata');
    const tema = j.temaSettimana?.nome ? ` · tema «${j.temaSettimana.nome}» (${j.temaSettimana.lingua || 'it'})` : '';
    if (l !== 'it' && j.temaSettimana && (j.temaSettimana.lingua || 'it') !== l) throw new Error(`tema della settimana non tradotto: ${j.temaSettimana.nome} (${j.temaSettimana.lingua || 'it'})`);
    return `giorno ${j.giorno}, ${v.indizi.length} indizi${tema}`;
  });
}
for (const l of LINGUE_GIOCO) {
  await prova('Diario e testi', `Diario della settimana in ${NOMI[l]}`, async () => {
    const j = json200(await http('/api/diario?lingua=' + l), 'diario ' + l);
    return `${(j.pagine || []).length} pagine: ${corto(j.pagine?.[0]?.testo, 90)}`;
  });
}
for (const l of LINGUE_GIOCO) {
  // l'italiano è dentro l'app (sasdItaliano): si scaricano solo le altre 5 lingue
  if (l !== 'it') await prova('Classica (motore e affinità)', `Motore parole ${NOMI[l]}`, async () => {
    const voc = await http(`/api/motore/${l}/vocabolario.txt`, {attesa: 120000});
    vero(voc.status === 200 && voc.buf.length > 100000, `vocabolario HTTP ${voc.status}, ${voc.buf.length} byte`);
    const righe = voc.buf.toString('utf8').split('\n').length;
    const vet = await http(`/api/motore/${l}/vettori.bin`, {attesa: 180000, binario: true});
    vero(vet.status === 200, `vettori HTTP ${vet.status}`);
    vero(vet.buf.length >= righe * 50 && vet.buf.length % righe === 0, `vettori ${vet.buf.length} byte non coerenti con ${righe} parole: l'app scarterebbe il motore`);
    return `${righe} parole, vettori ${(vet.buf.length / 1e6).toFixed(1)} MB (${vet.buf.length / righe} byte/parola), ${voc.ms + vet.ms} ms`;
  });
  await prova('Classica (motore e affinità)', `Punteggi di Mira ${NOMI[l]}`, async () => {
    const r = await http(`/api/affinita/mira/${l}`, {attesa: 120000});
    json200(r, 'affinita ' + l);
    const n = Object.keys(r.j.soluzioni || {}).length;
    vero(n > 50, `solo ${n} enigmi con punteggi`);
    return `versione ${r.j.versione}, ${n} enigmi, ${(r.buf.length / 1e6).toFixed(1)} MB`;
  });
}
await prova('Classica (motore e affinità)', 'Enigmi approvati dal server tradotti in 6 lingue', async () => {
  const j = json200(await http('/api/enigmi?approvati=1', {attesa: 60000}), '/api/enigmi');
  const lista = j.enigmi || j.lista || (Array.isArray(j) ? j : []);
  vero(lista.length > 0, `nessun enigma: ${corto(JSON.stringify(j))}`);
  const senza = {};
  for (const l of LINGUE_GIOCO.slice(1)) senza[l] = lista.filter(e => !e.lingue?.[l]?.indizi?.length).length;
  return `${lista.length} enigmi; senza traduzione: ${JSON.stringify(senza)}`;
});

// ---------------------------------------------------------------- 5. account di prova: registra, gioca, negozio, elimina
const suffisso = Date.now().toString(36).slice(-5);
const NICK = 'sentinella_' + suffisso;
const EMAIL = process.env.QA_EMAIL || `qa-sentinella-${suffisso}@cindrime.eu`;
// Le email vere (conferma e recupero) partono solo nei giri a mano: il giro di ogni giorno non manda posta
// (niente rimbalzi quotidiani che rovinano la reputazione di noreply@cindrime.eu).
const EMAIL_VERE = process.env.QA_EMAIL_VERE === '1';
const PW = 'Qa-' + Math.random().toString(36).slice(2) + '-9x';
let token = null, eliminato = false;
const acc = (rotta, corpo, opz = {}) => http('/api/acc/' + rotta, {token, corpo: corpo === null ? undefined : {lingua: 'it', ...(corpo || {})}, ...opz});

await prova('Account', 'Nick libero / nick occupato (appreview)', async () => {
  const a = await http('/api/acc/nick?n=' + NICK);
  const b = await http('/api/acc/nick?n=appreview');
  return `nuovo: ${corto(a.testo, 80)} · appreview: ${corto(b.testo, 80)}`;
});
await prova('Account', 'Registrazione con email (e codice di conferma)', async () => {
  const r = await http('/api/acc/registra', {corpo: {nick: NICK, nome: 'Marco', email: EMAIL, password: PW, conferma: EMAIL_VERE, lingua: 'it'}});
  const j = json200(r, 'registra');
  vero(j.token, 'nessun token');
  token = j.token;
  vero(j.profilo?.nick === NICK, 'profilo sbagliato');
  if (EMAIL_VERE) vero(j.confermaEmail?.inviato === true, `email di conferma NON partita: ${JSON.stringify(j.confermaEmail)}`);
  return `ok, ${r.ms} ms, codice amico ${j.profilo.codice}` + (EMAIL_VERE ? `, email di conferma partita (premio ${j.confermaEmail.premio})` : ', email non mandata (giro automatico)');
});
if (token) {
  await prova('Account', 'Profilo (io) al primo avvio', async () => {
    const j = json200(await acc('io', null), 'io');
    vero(j.profilo?.nick === NICK, 'nick diverso');
    return `monete ${j.economia?.monete ?? JSON.stringify(j.economia)}, admin=${j.profilo.admin}`;
  });
  await prova('Account', 'Esci e rientra con password', async () => {
    json200(await acc('esci', {}), 'esci');
    const vecchio = await acc('io', null);
    vero(vecchio.status === 401, `la sessione chiusa funziona ancora (HTTP ${vecchio.status})`);
    const r = json200(await http('/api/acc/entra', {corpo: {chi: NICK, password: PW}}), 'entra');
    token = r.token;
    const sb = await http('/api/acc/entra', {corpo: {chi: NICK, password: 'sbagliata-123'}});
    vero(sb.status === 401, `password sbagliata accettata? HTTP ${sb.status}`);
    return 'ok (sessione vecchia rifiutata, password sbagliata rifiutata)';
  });
  await prova('Account', 'Accesso anche con l’email', async () => {
    const r = json200(await http('/api/acc/entra', {corpo: {chi: EMAIL, password: PW}}), 'entra email');
    return r.profilo?.nick === NICK ? 'ok' : 'profilo diverso';
  });
  await prova('Account', 'Stato conferma email', async () => JSON.stringify(json200(await acc('email-stato', null), 'email-stato')));
  await prova('Account', 'Recupero password (email del codice)', async () => {
    const j = json200(await acc('recupera', {email: EMAIL_VERE ? EMAIL : 'nessuno-' + suffisso + '@example.com'}), 'recupera');
    return JSON.stringify(j);
  });
  await prova('Account', 'Recupero con codice sbagliato rifiutato', async () => {
    const r = await acc('reimposta', {email: EMAIL, codice: '000000', password: 'NuovaPw-123456'});
    vero(r.status >= 400 && r.j?.errore, `codice sbagliato accettato! HTTP ${r.status}`);
    return `HTTP ${r.status}: ${r.j.errore}`;
  });
  for (const [rotta, corpo] of [['economia', null], ['prodotti', null], ['pubblicita-stato', null], ['amici', null], ['inviti', null],
    ['sfide', null], ['club', null], ['lega', null], ['tornei', null], ['regali', {}], ['posta-cancellate', null],
    ['collezione-mondiale', null], ['espansioni', null], ['proposte', null], ['duello-inviti', null], ['attivita-amici', null],
    ['aethra-stato', null], ['percorso', null], ['preferenze-notifiche', null], ['eta', null], ['premio-circuito', null],
    ['classifica', {tipo: 'livello', ambito: 'tutti'}], ['classifica', {tipo: 'settimana', ambito: 'tutti'}],
    ['classifica', {tipo: 'mese', ambito: 'tutti'}], ['classifica', {tipo: 'duelli', ambito: 'tutti'}],
    ['classifica', {tipo: 'duelli', ambito: 'amici'}], ['profilo-pubblico', {nick: 'appreview'}]]) {
    await prova('Schermate dell’account', rotta + (corpo?.tipo ? ` (${corpo.tipo}/${corpo.ambito})` : ''), async () => {
      const r = await acc(rotta, corpo);
      const j = json200(r, rotta);
      if (rotta === 'pubblicita-stato') vero(!JSON.stringify(j).match(/"(attiva|attive|guadagni|interstiziali)":true/), `pubblicità accesa per il giocatore: ${corto(JSON.stringify(j))}`);
      if (rotta === 'classifica') vero(Array.isArray(j.classifica || j.lista || j.righe || j.giocatori) || JSON.stringify(j).length > 20, 'classifica vuota/strana');
      return `${r.ms} ms: ${corto(r.testo, 160)}`;
    });
  }
  await prova('Tornei', 'Elenco tornei con orari (fuso America/New_York)', async () => {
    const r = await http('/api/acc/tornei', {token, corpo: {lingua: 'en', fuso: 'America/New_York'}});
    const j = json200(r, 'tornei');
    return corto(r.testo, 300);
  });
  await prova('Tornei', 'Tornei con monete mai senza enigmi (riservati o catalogo)', async () => {
    const j = json200(await http('/api/tornei-pronti'), 'tornei-pronti');
    vero(j.pronti === true, `i tornei con monete non hanno enigmi: ${corto(JSON.stringify(j), 200)}`);
    return `riservati liberi ${j.riservatiLiberi}, catalogo ${j.ripiegoCatalogo ? 'acceso' : 'spento'} (${j.catalogo} enigmi in 6 lingue)`;
  });
  await prova('Tornei', 'Torneo in corso (scheda)', async () => corto(JSON.stringify(json200(await acc('torneo', {}), 'torneo')), 200));
  await prova('Negozio e monete', 'Acquisto finto rifiutato (nessuna moneta regalata)', async () => {
    const prima = json200(await acc('economia', null), 'economia').saldo?.monete;
    const r = await acc('acquisto-verifica', {transazione: 'falsa-' + suffisso, prodotto: 'monete_500', ricevuta: 'AAAA'});
    const dopo = json200(await acc('economia', null), 'economia').saldo?.monete;
    vero(dopo === prima, `monete cambiate da ${prima} a ${dopo} con una ricevuta falsa!`);
    return `HTTP ${r.status} ${corto(r.testo, 120)} · saldo invariato ${dopo}`;
  });
  await prova('Negozio e monete', 'Movimento esagerato rifiutato o limitato', async () => {
    const prima = json200(await acc('economia', null), 'economia').saldo?.monete ?? 0;
    const r = await acc('movimento', {voce: 'lampo', monete: 999999, chiave: 'qa-' + suffisso});
    const dopo = json200(await acc('economia', null), 'economia').saldo?.monete ?? 0;
    vero(dopo - prima < 1000, `+${dopo - prima} monete con una sola richiesta falsa!`);
    return `HTTP ${r.status} · da ${prima} a ${dopo}`;
  });
  await prova('Negozio e monete', 'Ruota della fortuna (giro gratis)', async () => {
    const r = await acc('ruota-gira', {chiave: 'qa-ruota-' + suffisso});
    return `HTTP ${r.status}: ${corto(r.testo, 200)}`;
  });
  await prova('Negozio e monete', 'Plus non acquistabile senza pagamento', async () => {
    const r = await acc('plus-acquista', {chiave: 'qa-plus-' + suffisso});
    vero(!(r.status === 200 && r.j?.ok === true && r.j?.plus), `Plus attivato senza pagare: ${corto(r.testo)}`);
    return `HTTP ${r.status}: ${corto(r.testo, 150)}`;
  });
  await prova('Account', 'Eliminazione dell’account (richiesta Apple)', async () => {
    const no = await acc('elimina-account', {});
    vero(no.status === 400, `senza conferma HTTP ${no.status}`);
    const j = json200(await acc('elimina-account', {conferma: 'ELIMINA'}), 'elimina-account');
    eliminato = true;
    const dopo = await http('/api/acc/entra', {corpo: {chi: NICK, password: PW}});
    vero(dopo.status === 401, `dopo l'eliminazione si entra ancora (HTTP ${dopo.status})`);
    return `ok, cancellate ${JSON.stringify(j.cancellate)}`;
  });
}

// ---------------------------------------------------------------- 6. pagine di condivisione e admin (sola lettura)
await prova('Sito e link', 'Pagina sfida /e/<enigma> con tasto App Store', async () => {
  const d = await http('/api/daily?lingua=it');
  const id = d.j?.enigma?.id || 'aehtra-1';
  const r = ok200(await http('/e/' + encodeURIComponent(id)), '/e/');
  const store = /apps\.apple\.com[^"']*id6844633164/.test(r.testo);
  vero(store, 'la pagina sfida non porta all’App Store (id6844633164)');
  return `ok, ${r.testo.length} car.`;
});
await prova('Sito e link', 'Scheda Daily condivisa', async () => {
  const d = await http('/api/daily?lingua=en');
  const r = await http(`/daily/scheda/en/${encodeURIComponent(d.j?.enigma?.id || 'x')}/1/2`);
  vero(r.status === 200, `HTTP ${r.status}`);
  return `${r.h.get('content-type')} ${r.buf.length} byte`;
});
if (process.env.AFFINITY_TOKEN) {
  await prova('Server (admin, sola lettura)', 'Errori ultime 24 ore e ultimo backup', async () => {
    const r = ok200(await http('/api/admin/stato?k=' + encodeURIComponent(process.env.AFFINITY_TOKEN)), 'admin/stato');
    const dd = [...r.testo.matchAll(/<dt>([^<]+)<\/dt><dd>([^<]+)<\/dd>/g)].map(m => `${m[1]}: ${m[2]}`);
    const min = Number(/backup completo<\/dt><dd>(\d+)/.exec(r.testo)?.[1]);
    vero(!(min > 26 * 60), `ultimo backup completo ${min} minuti fa`);
    return dd.join(' · ');
  });
}

// ---------------------------------------------------------------- nome della guida
await prova('Nome della guida', 'I testi pubblicati dicono Mira e non Surrexi', async () => {
  const file = ['/app.webmanifest', '/contenuti/lezioni.json', '/gioco/main.dart.js',
    ...LINGUE_GIOCO.filter(l => l !== 'it').map(l => `/gioco/assets/assets/lingue/${l}.json`)];
  let mira = 0;
  for (const f of file) {
    const r = ok200(await http(f, {segui: true}), f);
    vero(!NOME_VECCHIO.test(r.testo), `${f}: c'è ancora «Surrexi»: ${corto(conNomeVecchio.get(BASE + f))}`);
    mira += (r.testo.match(/\bMira\b/g) || []).length;
  }
  vero(mira > 0, 'il nome Mira non compare mai: file sbagliati?');
  return `${file.length} file, «Mira» ${mira} volte`;
});
await prova('Nome della guida', 'Nessuna risposta del server dice Surrexi', async () => {
  if (!conNomeVecchio.size) return 'nessuna, in tutto il giro';
  // può venire anche da un testo scritto da un giocatore: si segnala senza bloccare
  return '⚠️ AVVISO: ' + [...conNomeVecchio].map(([u, t]) => `${u.replace(BASE, '')} «${corto(t, 120)}»`).join(' | ');
});

// ---------------------------------------------------------------- rapporto
const ko = risultati.filter(r => !r.ok);
let md = `# Verifica server Allusive (${BASE})\n\n${new Date().toISOString()} · ${risultati.length - ko.length} ok, ${ko.length} da sistemare\n\n`;
const avvisi = risultati.filter(r => r.ok && r.dett.includes('AVVISO'));
if (avvisi.length) md += '## Avvisi (non bloccano)\n\n' + avvisi.map(r => `- ${r.gruppo} · ${r.nome}: ${r.dett}`).join('\n') + '\n\n';
if (ko.length) md += '## Da sistemare\n\n' + ko.map(r => `- **${r.gruppo} · ${r.nome}**: ${r.dett}`).join('\n') + '\n\n';
let gruppo = '';
md += '## Tutto\n\n';
for (const r of risultati) {
  if (r.gruppo !== gruppo) { gruppo = r.gruppo; md += `\n### ${gruppo}\n\n`; }
  md += `- ${r.ok ? '✅' : '❌'} ${r.nome} (${r.ms} ms): ${r.dett}\n`;
}
if (token && !eliminato) md += `\n⚠️ Account di prova ${NICK} NON eliminato.\n`;
console.log(md);
writeFileSync('verifica-server.json', JSON.stringify({base: BASE, quando: new Date().toISOString(), nick: NICK, eliminato, risultati}, null, 1));
writeFileSync('verifica-server.md', md);
if (process.env.GITHUB_STEP_SUMMARY) appendFileSync(process.env.GITHUB_STEP_SUMMARY, md);
process.exitCode = ko.length ? 1 : 0;
