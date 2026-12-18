import {test} from 'node:test';
import assert from 'node:assert/strict';
import {enigmi, inLingua, formeIn, rispostaEsatta} from "./percorsi.js";
import revisioni from './testi_approvati.json' with {type:'json'};
import {testoGioco, improntaTesti} from './testi_approvati.js';
import catalogo from '../apps/gioco/assets/dati/enigmi.json' with {type:'json'};
import traduzioni from '../apps/gioco/assets/dati/enigmi_lingue.json' with {type:'json'};

const lingue = ['it','en','fr','de','es','pt'];
const normalizza = s => s.normalize('NFD').replace(/\p{M}/gu,'').toLowerCase().replace(/[^\p{L}\d]+/gu,' ').trim();
function verifica(id, x, spiegazioni=true) {
  assert.ok(x?.accettate?.length, id);
  for (const campo of ['accettate','indizi',...(spiegazioni ? ['spiegazioni'] : [])]) {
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
  assert.ok(Object.keys(revisioni).length >= 403);
  for (const x of inclusi) {
    verifica(x.id, {indizi:x.indizi,accettate:x.forme}, false);
    for (const l of lingue.slice(1)) verifica(x.id+' '+l, traduzioni[x.id].lingue[l]);
    if (revisioni[x.id]) {
      assert.equal(revisioni[x.id].parola, x.parola);
      assert.deepEqual(revisioni[x.id].lingue.it.indizi,x.indizi);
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
