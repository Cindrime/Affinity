import {test} from 'node:test';
import assert from 'node:assert/strict';
import {enigmi, inLingua, formeIn, rispostaEsatta} from "./percorsi.js";
import revisioni from './testi_approvati.json' with {type:'json'};
import {testoGioco, improntaTesti} from './testi_approvati.js';
import catalogo from '../apps/gioco/assets/dati/enigmi.json' with {type:'json'};
import traduzioni from '../apps/gioco/assets/dati/enigmi_lingue.json' with {type:'json'};

const lingue = ['it','en','fr','de','es','pt'];
const normalizza = s => s.normalize('NFD').replace(/\p{M}/gu,'').toLowerCase().replace(/[^\p{L}\d]+/gu,' ').trim();
function verifica(id, x) {
  assert.ok(x?.accettate?.length, id);
  for (const campo of ['accettate','indizi','spiegazioni']) {
    const lista = x[campo];
    assert.ok(Array.isArray(lista) && lista.every(s => typeof s === 'string' && s.trim() && !/[\uFFFD\u4e00-\u9fff]/u.test(s)), id+' '+campo);
    if (campo !== 'accettate') assert.equal(lista.length, 5, id+' '+campo);
  }
  assert.equal(new Set(x.indizi.map(normalizza)).size, 5, id);
  for (const s of x.indizi) for (const a of x.accettate) {
    assert.ok(!(' '+normalizza(s)+' ').includes(' '+normalizza(a)+' '), id+' '+a+' → '+s);
  }
}

test('Catalogo incluso e schede approvate hanno cinque indizi in ogni lingua', () => {
  const inclusi = [...catalogo.enigmi,...catalogo.classicaExtra];
  assert.ok(inclusi.length >= 392);
  assert.ok(Object.keys(revisioni).length >= 407);
  for (const x of inclusi) {
    verifica(x.id, {indizi:x.indizi,accettate:x.forme,spiegazioni:x.spiegazioni});
    for (const l of lingue.slice(1)) verifica(x.id+' '+l, traduzioni[x.id].lingue[l]);
    if (revisioni[x.id]) {
      assert.equal(revisioni[x.id].parola, x.parola);
      assert.deepEqual(revisioni[x.id].lingue.it.indizi,x.indizi);
      assert.deepEqual(revisioni[x.id].lingue.it.spiegazioni,x.spiegazioni);
      for (const l of lingue.slice(1)) for (const k of ['indizi','accettate','spiegazioni'])
        assert.deepEqual(revisioni[x.id].lingue[l][k],traduzioni[x.id].lingue[l][k]);
    }
  }
  for (const [id,r] of Object.entries(revisioni)) {
    assert.ok(r.lingue.it.accettate.map(normalizza).includes(normalizza(r.parola)),id+' '+r.parola);
    for (const l of lingue) verifica(id+' '+l,r.lingue[l]);
  }
});

test('Le correzioni non cambiano la fonte e rispettano le revisioni successive', () => {
  const id = 'aehtra-824';
  const v = {id, parola:'sollievo', stato:'ok', indizi:['a','b','c','d','e'], lingue:{en:{accettate:['relief']}}};
  const r = revisioni[id];
  const originale = r.originale;
  try {
    r.originale = improntaTesti(v);
    const gioco = testoGioco(v);
    assert.equal(gioco.parola,'bassorilievo');
    assert.equal(v.parola,'sollievo');
    assert.equal(gioco.lingue.es.accettate[0],'bajorrelieve');
    assert.equal(gioco.lingue.pt.accettate[0],'baixo-relevo');
    for (const modifica of [{id:'sconosciuto'},{stato:'no'},{indizi:['nuovo']},{lingue:{fr:{accettate:['révision']}}}]) {
      const altro = {...v,...modifica};
      assert.equal(testoGioco(altro),altro);
    }
    assert.equal(testoGioco(undefined), undefined);
  } finally { r.originale = originale; }
});

test('Il motore mostra la versione richiesta e riconosce le soluzioni localizzate', () => {
  const online = Object.entries(revisioni).map(([id,r]) =>
    ({id, parola:r.parola, forme:r.lingue.it.accettate, indizi:r.lingue.it.indizi, lingue:r.lingue}));
  assert.equal(enigmi.size, catalogo.enigmi.length + catalogo.classicaExtra.length);
  for (const e of [...enigmi.values(), ...online]) for (const l of lingue) {
    const x = inLingua(e,l);
    if (l !== 'it') assert.notEqual(x,e,e.id+' '+l);
    const risposte = l === 'it' ? [e.parola,...e.forme] : e.lingue[l].accettate;
    assert.equal(x.parola,l === 'it' ? risposte[0] : risposte[0].toLowerCase(),e.id+' '+l);
    assert.deepEqual(x.indizi,l === 'it' ? e.indizi : e.lingue[l].indizi);
    const forme = formeIn(e,l);
    for (const a of risposte) assert.ok(rispostaEsatta(forme,a,l),e.id+' '+l+' '+a);
  }
});

test('Le varianti non assegnano punti a soluzioni di significato diverso', () => {
  for (const [id, l, corretta, errata] of [
    ['aehtra-778','it','minotauro','Minosse'],
    ['aehtra-782','it','sushi','sashimi'],
    ['aehtra-824','it','bassorilievo','sollievo'],
    ['aehtra-824','es','bajorrelieve','alivio'],
    ['aehtra-824','pt','baixo-relevo','alívio'],
    ['aehtra-846','fr','crèche','prépuce'],
    ['aehtra-861','pt','geada','orvalho']
  ]) {
    const forme = revisioni[id].lingue[l].accettate;
    assert.ok(rispostaEsatta(forme,corretta,l),id+' '+corretta);
    assert.ok(!rispostaEsatta(forme,errata,l),id+' '+errata);
  }
});

import fonti from './revisione_catalogo.json' with {type:'json'};
import riservati from './testi_riservati.json' with {type:'json'};
import inattivi from './testi_inattivi.json' with {type:'json'};
import {testoRiservato} from './testi_riservati.js';

test('Archivio editoriale in sei lingue, senza riattivare scarti o sostituire modifiche admin', () => {
  for (const fonte of fonti) {
    const {id, parola, destinazione} = fonte;
    if (revisioni[id]) continue;
    const scarto = ['duplicato','revisione'].includes(destinazione);
    const scheda = (scarto ? inattivi : riservati)[id];
    assert.equal(scheda.parola,parola);
    for (const l of lingue) verifica(id+' '+l,scheda.lingue[l]);
    const v = {id, parola, stato:'ok', indizi:fonte.indizi ?? fonte.originali};
    if (scarto) {
      assert.equal(testoRiservato(v),v);
      continue;
    }
    const vista = testoRiservato(v);
    assert.deepEqual(vista.lingue,scheda.lingue);
    assert.deepEqual(vista.indizi,scheda.lingue.it.indizi);
    for (const cambio of [{stato:'no'}, {indizi:['Aggiornato']}, {parola:'altra'}]) {
      const altro = {...v,...cambio};
      assert.equal(testoRiservato(altro),altro);
    }
    const en = {indizi:['New clue'],accettate:['new']};
    assert.deepEqual(testoRiservato({...v,lingue:{en}}).lingue.en,en);
  }
  assert.equal(Object.keys(riservati).length,24);
  assert.equal(Object.keys(inattivi).length,12);
});

import attesa from './testi_da_confrontare.json' with {type:'json'};

test('Le proposte storiche sono complete e separate dai cataloghi del gioco', () => {
  assert.equal(Object.keys(attesa).length,13);
  for (const [id,r] of Object.entries(attesa)) {
    assert.ok(!enigmi.has(id) && !revisioni[id] && !riservati[id] && !inattivi[id],id);
    assert.ok(r.lingue.it.accettate.map(normalizza).includes(normalizza(r.parola)),id+' '+r.parola);
    for (const l of lingue) verifica(id+' '+l,r.lingue[l]);
  }
});

import coda from './testi_in_revisione.json' with {type:'json'};

test('Le 55 proposte Da Surrexi restano fuori dal gioco e rispettano le segnalazioni', () => {
  assert.equal(Object.keys(coda).length,55);
  for (const [id,r] of Object.entries(coda)) {
    assert.ok(!enigmi.has(id) && !revisioni[id] && !riservati[id] && !inattivi[id] && !attesa[id],id);
    assert.ok(r.parolaArchivio && r.lingue.it.accettate.map(normalizza).includes(normalizza(r.parola)),id);
    for (const l of lingue) verifica(id+' '+l,r.lingue[l]);
    const v = {id,stato:'revisione',parola:r.parolaArchivio};
    assert.equal(testoRiservato(testoGioco(v)),v);
  }
  for (const [n,esatte] of [[748,['politeia']],[741,['Francia']],[487,['smeriglio']],
      [403,['pizzaiuolo','pizzaiolo']],[450,['passerotto']],[419,['monolito']]]) {
    const it = coda['aehtra-'+n].lingue.it;
    for (const soluzione of esatte) assert.ok(it.accettate.map(normalizza).includes(normalizza(soluzione)),soluzione);
  }
});

import extraAdmin from './testi_riservati_admin.json' with {type:'json'};

test('Le versioni riservate monolingui richiedono corrispondenza fra ID, parola e cinque indizi', () => {
  for (const [id,r] of Object.entries(extraAdmin)) {
    assert.ok(!enigmi.has(id) && !revisioni[id] && !riservati[id] && !inattivi[id] && !attesa[id] && !coda[id],id);
    assert.equal(r.originali.length,5);
    const v = {id,stato:'ok',parola:r.parola,indizi:r.originali};
    const corretto = testoRiservato(v);
    assert.deepEqual(corretto.lingue,r.lingue);
    for (const l of lingue) verifica(id+' '+l,corretto.lingue[l]);
    for (const cambio of [{stato:'no'}, {indizi:['Aggiornato']}, {parola:'altra'}]) {
      const altro = {...v,...cambio};
      assert.equal(testoRiservato(altro),altro);
    }
  }
});

import indice from './indice_proposte_admin.json' with {type:'json'};
import associati from './testi_admin_associati.json' with {type:'json'};
import scartati from './testi_scartati_admin.json' with {type:'json'};
import confronto from './confronto_admin.json' with {type:'json'};

test('Le 54 proposte hanno ID distinti e conservano i riferimenti del pannello', () => {
  assert.equal(attesa['aehtra-640'].parola,'balsamina');
  assert.equal(associati[indice.girasole].parola,'girasole');
  assert.equal(Object.keys(indice).length,54);
  assert.equal(new Set(Object.values(indice)).size,54);
  for (const [origine,id] of Object.entries(indice)) {
    assert.equal(associati[id].parolaArchivio,origine);
    assert.ok(associati[id].estrattoOriginaleAdmin?.trim(),id);
  }
  assert.equal(indice.bussola,'aehtra-604');
  assert.equal(associati['aehtra-423'].parolaArchivio,'bussola');
});

test('Le proposte amministrative sono complete, separate per stato e fuori dal gioco', () => {
  const visti = new Set([...enigmi.keys(), ...[revisioni,riservati,inattivi,attesa,coda,extraAdmin].flatMap(Object.keys)]);
  assert.equal(Object.keys(associati).length,114);
  assert.equal(Object.keys(scartati).length,9);
  function controlla(r) {
    assert.ok(r.parolaArchivio && r.lingue.it.accettate.map(normalizza).includes(normalizza(r.parola)),r.parola);
    for (const l of lingue) verifica(r.parolaArchivio+' '+l,r.lingue[l]);
  }
  for (const gruppo of [associati,scartati]) for (const [id,r] of Object.entries(gruppo)) {
    assert.ok(!visti.has(id),id);
    visti.add(id);
    controlla(r);
    const v = {id,stato:gruppo===associati?'ok':'no',parola:r.parolaArchivio,indizi:[]};
    assert.equal(testoRiservato(testoGioco(v)),v);
  }
  const sospesi = new Set(confronto.idSenzaTesto);
  assert.equal(sospesi.size,11);
  for (const r of confronto.proposte) {
    assert.ok(!('id' in r));
    assert.equal(new Set(r.idCandidati).size,2);
    for (const id of r.idCandidati) sospesi.add(id);
    controlla(r);
  }
  assert.equal(sospesi.size,34);
  for (const id of sospesi) assert.ok(!visti.has(id),id);
  assert.equal(confronto.proposte.filter(r=>r.stato==='no').length,18);
  assert.equal(confronto.proposte.filter(r=>r.stato==='ok').length,3);
});
