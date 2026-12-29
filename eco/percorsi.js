import { senzaParticella } from './particelle.js';
import fileCatalogo from '../apps/gioco/assets/dati/enigmi.json' with { type: 'json' };
import fileRevisione from './revisione_catalogo.json' with { type: 'json' };
import {leggiRevisione} from './cataloghi_storici_5a.js';
import datiTraduzioni from '../apps/gioco/assets/dati/enigmi_lingue.json' with { type: 'json' };
import {leggiTraduzioni} from './dati_enigmi_5a.js';
import { PREZZI_ESPANSIONI, normalizza } from './config.js';
import {leggiCatalogoBase} from './catalogo_base_5a.js';
import { LINGUE, baseDi, copre } from './lingue_enigma.js';

const traduzioni=leggiTraduzioni(datiTraduzioni);
const catalogo=leggiCatalogoBase(fileCatalogo);
// Una lista vuota genererebbe partite senza enigma e progressi incompleti.
if(!catalogo) throw new Error('Catalogo di gioco non disponibile');
const revisione=leggiRevisione(fileRevisione);
export const percorsi = catalogo.percorsi;
// dicembre 2026: ogni enigma del catalogo porta anche etichetta e versioni nelle altre 5 lingue
// (dalla revisione approvata da Andrei, strumenti/lingue/catalogo_lingue.py)
export const enigmi = new Map([...catalogo.enigmi, ...catalogo.classicaExtra].map(e => [e.id, traduzioni[e.id] ? { ...e, ...traduzioni[e.id] } : e]));
export const LINGUE_GIOCO = LINGUE;
export const linguaValida = (x) => LINGUE_GIOCO.includes(x) ? x : 'it';
// Enigmi approvati di Mira, ognuno con le lingue che ha: li aggiorna il server (Utenti.poolV2) e valgono per duelli e risposte.
export const enigmiV2 = new Map();
export const enigmaDa = (id) => enigmi.get(id) ?? enigmiV2.get(id);
// L'enigma visto da un giocatore di quella lingua: stessa parola, indizi e risposte nella sua lingua.
// Se quella lingua manca resta com'è (di solito in italiano): chi sceglie gli enigmi usa prima `copre`.
export function inLingua(e, lingua) {
  const x = e && lingua && lingua !== baseDi(e) && e.lingue && e.lingue[lingua];
  if (!x || !Array.isArray(x.accettate) || !x.accettate.length || !Array.isArray(x.indizi) || x.indizi.length < 3) return e;
  const parola = String(x.accettate[0]).toLowerCase();
  return { ...e, parola, forme: x.accettate.map((a) => String(a).toLowerCase()), indizi: x.indizi, ...(x.spiegazioni ? { spiegazioni: x.spiegazioni } : {}), lingua };
}
// Forme accettate per quella lingua (l'italiano: parola + forme di sempre)
export const formeIn = (e, lingua) => { const v = inLingua(e, lingua); return [v.parola, ...(v.forme || [])]; };
// Etichetta di ogni enigma (dicembre 2026): «internazionale» se esiste e regge in tutte e 6 le lingue,
// altrimenti il codice della sola lingua in cui vale. Solo gli internazionali vanno in 1v1, tornei e Daily,
// così due giocatori di lingue diverse hanno sempre lo stesso enigma. Senza etichetta vale come internazionale.
export const internazionale = (x) => { const e = typeof x === 'string' ? enigmi.get(x) : x; return !e || !e.portata || e.portata === 'internazionale'; };
export const soloInternazionali = (lista) => { const f = lista.filter(internazionale); return f.length ? f : lista; };
// L'enigma [id] vale per tutte queste lingue? [portate]: etichette cambiate dall'admin sul catalogo (id → lingua).
// Senza elenco di lingue vale la regola di prima: solo gli internazionali.
export function vaBenePer(id, lingue, portate) {
  const e = enigmaDa(id), portata = portate?.get(id);
  if (!lingue?.length) return internazionale(e) && !portata;
  return copre(portata ? { ...e, portata } : e, lingue);
}
const formeClassiche = new Set([...percorsi.solo, ...percorsi.classica].flatMap(id => {
  const e = enigmi.get(id);
  return [e.parola, ...e.forme].map(normalizza);
}));
const testoRisposta = x => typeof x === 'string' ? x.trim().toLowerCase().normalize('NFC').replace(/[’`]/g, "'").replace(/\s+/g,' ').replace(/[^\x00-\x7f]+/g, latina) : '';
const conSeparatori = /[\s'‐‑–-]/;
const unita = x => x.replace(/[\s.'‐‑–-]/g, '');
// Lettere che nessuna delle sei tastiere ha, nei nomi propri («Søren», «Ibrahimović»): valgono la lettera semplice.
const latina = x => x.replace(/[^\x00-\x7fàèéìòùáíóúçâêîôûãõñäöüßëïœæ]/g, c => ({ ø: 'o', ł: 'l', đ: 'd', ð: 'd', ı: 'i', þ: 'th' })[c] ?? c.normalize('NFD').replace(/[\u0300-\u036f]/g, ''));
const senzaSegni = x => testoRisposta(x).normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/ß/g, 'ss');
// Nelle altre lingue (lingua diversa da 'it') vale anche senza accenti/umlaut: «Bruecke» no, ma «brucke» = «brücke».
// In italiano resta esatta (papa ≠ papà).
export function rispostaEsatta(forme, tentativo, lingua = 'it') {
  if (confrontaRisposta(forme, tentativo, lingua)) return true;
  // «to whisper» = «whisper», in un verso e nell'altro (particelle.js)
  const t = testoRisposta(tentativo), solo = senzaParticella(t, lingua);
  const nude = forme.map(x => senzaParticella(testoRisposta(x), lingua));
  if (solo === t && nude.every((x, i) => x === testoRisposta(forme[i]))) return false;
  return confrontaRisposta([...forme, ...nude], solo, lingua) || confrontaRisposta(nude, t, lingua);
}
function confrontaRisposta(forme, tentativo, lingua) {
  const t = testoRisposta(tentativo);
  if (t === '') return false;
  if (forme.some(x => testoRisposta(x) === t)) return true;
  // Spazi, trattini e apostrofi non contano in nessuna lingua («buconero» = «buco nero», 29/12/2026): la stessa regola
  // dell'app. Gli accenti in italiano contano ancora per le parole sole (papa ≠ papà), non per quelle composte.
  const p = unita(t);
  if (p === '') return false;
  if (forme.some(x => unita(testoRisposta(x)) === p)) return true;
  const q = senzaSegni(p);
  if (forme.some(x => conSeparatori.test(testoRisposta(x)) && senzaSegni(unita(testoRisposta(x))) === q)) return true;
  if (lingua === 'it') return false;
  const s = senzaSegni(tentativo);
  return forme.some(x => senzaSegni(x) === s);
}
export function soluzioneClassica(e) {
  return [e.parola, e.parolaIt, ...(e.forme || [])].filter(Boolean).some(f => formeClassiche.has(normalizza(f)));
}
// Duelli: una sola coda per tutte le lingue. L'enigma deve esserci nelle lingue di chi gioca ([lingue]): può averne
// anche solo due o tre. Nei classificati entrano anche gli enigmi approvati di Mira (enigmiV2).
export const idsV2 = () => [...enigmiV2.keys()];
export function scegliDuello(classica, proposto, esclusi = [], { lingue, portate } = {}) {
  const adatto = id => vaBenePer(id, lingue, portate);
  const candidati = (classica ? percorsi.classica.filter(id => !esclusi.includes(id)) : [...percorsi.classificata, ...idsV2()]).filter(adatto);
  const deiFissi = percorsi.classica.filter(adatto);
  const lista = candidati.length ? candidati : deiFissi.length ? deiFissi : soloInternazionali(percorsi.classica);
  if (lista.includes(proposto)) return proposto;
  // Classica varia (14/12/2026): il telefono può proporre anche un enigma approvato (enigmiV2);
  // lo sceglie lui (interruttore admin funzioni.classica_varia), qui si accetta se non è tra gli esclusi.
  if (classica && enigmiV2.has(proposto) && !esclusi.includes(proposto) && adatto(proposto)) return proposto;
  return lista[crypto.getRandomValues(new Uint32Array(1))[0] % lista.length];
}
export const inPoolDuello = (classica, id) => (classica ? percorsi.classica : percorsi.classificata).includes(id) || enigmiV2.has(id);

async function storicoClassico(txn, uid) {
  const prefix = 'mv:' + uid + ':';
  let start = prefix;
  for (;;) {
    const movimenti = await txn.list({ prefix, start, limit: 128 });
    for (const [k, movimento] of movimenti) {
      if (movimento.tipo === 'classica' && movimento.chiave?.startsWith('classica:')) return true;
      start = k + '\u0000';
    }
    if (movimenti.size < 128) return false;
  }
}

async function recuperaPercorso(txn, uid) {
  const chiave = 'percorso:' + uid;
  const salvato = await txn.get(chiave);
  if (salvato) return salvato;
  // Solo i duelli classificati modificano questo rating. Il registro classico
  // documenta la partecipazione, ma non contiene l'ID dell'enigma vinto.
  const classificata = (await txn.get('de:' + uid)) != null;
  const classica = classificata || await storicoClassico(txn, uid);
  const p = { solo: classica ? [...percorsi.solo] : [], vittorie: classificata ? 10 : 0 };
  if (classica) p.preesistente = true;
  await txn.put(chiave, p);
  return p;
}

export async function percorsoUtente(st, uid) {
  return (await st.get('percorso:' + uid)) ?? st.transaction(txn => recuperaPercorso(txn, uid));
}

export async function registraSolo(st, uid, soluzioni) {
  return st.transaction(async txn => {
    const p = await recuperaPercorso(txn, uid);
    const precedenti = p.solo.length;
    for (const id of percorsi.solo.slice(precedenti)) {
      // la soluzione può essere in una qualsiasi delle 6 lingue (il giocatore può aver cambiato lingua a metà)
      const e = enigmi.get(id), x = soluzioni?.[id];
      if (!rispostaEsatta(e.forme, x) && !LINGUE_GIOCO.some(l => l !== 'it' && inLingua(e, l) !== e && rispostaEsatta(formeIn(e, l), x, l))) break;
      p.solo.push(id);
    }
    if (p.solo.length !== precedenti) await txn.put('percorso:' + uid, p);
    return p;
  });
}
export async function registraVittoria(st, d, uid) {
  // contano anche le vittorie sugli enigmi approvati in 6 lingue della Classica varia (sempre 10 enigmi diversi)
  if (!d.classica || !d.b || d.a.bot || d.nonVerificata || !(percorsi.classica.includes(d.enigma) || enigmiV2.has(d.enigma))) return;
  if (d.motivo === "resa" || d.motivo === "abbandono") return;
  if (d.b.bot && !(d.b.rivale && d.a.id === uid && d.a.risolta)) return;
  await st.transaction(async txn => {
    const p = await recuperaPercorso(txn, uid);
    const vinte = p.classicheRisolte || [];
    // chi gioca dal PC può non aver fatto i dieci enigmi di Solo: le sue vittorie contano lo stesso (22/12/2026)
    if (p.vittorie >= 10 || vinte.includes(d.enigma)) return;
    const k = 'vittoria-classica:' + d.codice + ':' + d.t;
    if (await txn.get(k)) return;
    await txn.put(k, true);
    await txn.put('percorso:' + uid, { ...p, classicheRisolte: [...vinte,d.enigma], vittorie: p.vittorie + 1 });
  });
}

// Un solo passaggio editoriale. Controlla prima tutte le copie vive: nessun
// acquisto, modifica successiva dell'admin o enigma Daily viene sovrascritto.
export async function applicaRevisione(st, chi, ora) {
  return st.transaction(async txn => {
    const marker = 'editoriale:catalogo-2026-12';
    const gia = await txn.get(marker);
    if (gia) return { ...gia, gia: true };
    if (!revisione) return {errore:'indisponibile',status:503};
    const data = new Date(ora).toISOString();
    const daily = new Set([...(await txn.get('dyCoda') || []),
      await txn.get('dy:' + new Date(ora).toLocaleDateString('sv-SE', { timeZone: 'Europe/Rome' }))]);
    const records = new Map();
    const key = id => 'q:' + id.slice(7).padStart(9, '0');
    for (const r of revisione) {
      const v = await txn.get(key(r.id));
      if (!v || v.stato !== 'ok' || v.parola !== r.parola ||
          JSON.stringify(v.indizi) !== JSON.stringify(r.originali) ||
          daily.has(r.id) || await txn.get('ris:' + r.id) || await txn.get('pa:' + r.id)) {
        return { errore: 'Il catalogo è cambiato: ricontrolla ' + r.id + ' (' + r.parola + ').', status: 409 };
      }
      records.set(r.id, v);
    }
    const gruppi = new Map(Object.entries(percorsi.espansioni).map(([nome, ids]) => [nome, [...ids]]));
    for (const ids of gruppi.values()) {
      for (const id of ids) {
        if (await txn.get('pa:' + id) || await txn.get('ris:' + id) || await txn.get('cb:' + id)) {
          return { errore: 'Assegnazione o revisione esistente per ' + id, status: 409 };
        }
      }
    }
    for (const r of revisione) {
      const v = records.get(r.id);
      if (r.forme) v.forme = r.forme;
      if (r.indizi) { v.indizi = r.indizi; v.definizione = r.indizi.at(-1); }
      if (['duplicato', 'revisione'].includes(r.destinazione)) {
        v.stato = 'no';
        v.motivo = r.motivo;
      } else if (r.destinazione === 'torneo-party') {
        await txn.put('ris:' + v.id, { dest: 'torneo-party', chi, t: data });
      } else if (r.destinazione !== 'classica') {
        if (!gruppi.has(r.destinazione)) gruppi.set(r.destinazione, []);
        gruppi.get(r.destinazione).push(v.id);
      }
      await txn.put(key(v.id), { ...v, revisionato: data });
    }
    let num = await txn.get('pkN') || 0;
    for (const [titolo, ids] of gruppi) {
      const id = 'esp-' + (++num), taglia = ids.length === 5 ? 'piccolo' : 'medio';
      for (const eid of ids) {
        if (enigmi.has(eid)) await txn.put('base:' + eid, { ...enigmi.get(eid), stato: 'ok' });
        await txn.put('ris:' + eid, { dest: 'espansioni', espansione: id, chi, t: data });
        await txn.put('pa:' + eid, id);
      }
      await txn.put('pk:' + id, { id, titolo, tema: titolo, taglia, enigmi: ids,
        versione: 1, stato: 'bozza', manuale: true, creato: data, prezzoMonete: PREZZI_ESPANSIONI[taglia],
        audit: [{ chi, t: data, azione: 'Revisione del catalogo' }] });
    }
    await txn.put('pkN', num);
    await txn.put('qVersione', (await txn.get('qVersione') || 0) + 1);
    const risultato = { ok: true, pacchetti: gruppi.size, revisionati: revisione.length };
    await txn.put(marker, risultato);
    return risultato;
  });
}
