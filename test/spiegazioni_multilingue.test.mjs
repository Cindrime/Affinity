import assert from 'node:assert/strict';
import test from 'node:test';
import {enigmi, inLingua, LINGUE_GIOCO} from '../eco/percorsi.js';
import approvati from '../eco/testi_approvati.json' with {type:'json'};
import riservati from '../eco/testi_riservati.json' with {type:'json'};
import extra from '../eco/testi_riservati_admin.json' with {type:'json'};

const normalizza = s => s.normalize('NFKC').toLowerCase().replace(/[^\p{L}\d]/gu, '');
const schede = new Map(enigmi);
for (const fonte of [approvati, riservati, extra]) {
  for (const [id, {parola, lingue}] of Object.entries(fonte)) {
    const scheda = {id, parola, lingue, ...lingue.it};
    if (!schede.has(id)) schede.set(id, scheda);
    else for (const l of LINGUE_GIOCO) {
      assert.deepEqual(inLingua(schede.get(id), l).spiegazioni, lingue[l].spiegazioni, id + ' ' + l);
    }
  }
}

for (const l of LINGUE_GIOCO) {
  test(l + ' · cinque spiegazioni distinte nella lingua dell’enigma, anche nei contenuti riservati', () => {
    for (const [id, scheda] of schede) {
      const dove = id + ' ' + l;
      const {indizi, spiegazioni} = inLingua(scheda, l);
      assert.equal(indizi.length, 5, dove);
      assert.equal(spiegazioni.length, indizi.length, dove);
      if (l !== 'it') assert.deepEqual(spiegazioni, scheda.lingue[l].spiegazioni, dove);
      const testi = new Set(indizi.map(normalizza));
      for (const [i, s] of spiegazioni.entries()) {
        const riga = dove + ' #' + (i + 1);
        assert.equal(s, s.trim(), riga);
        assert.doesNotMatch(s, /[\u0000-\u001f\ufffd{}]|\b(?:TODO|FIXME)\b/u, riga);
        const testo = normalizza(s);
        assert.ok(testo && !testi.has(testo), riga + ' · testo vuoto o ripetuto');
        testi.add(testo);
      }
    }
  });

  test(l + ' · il 25 dicembre è una celebrazione condivisa da molte comunità', () => {
    const natale = approvati['aehtra-498'].lingue[l];
    const i = natale.indizi.findIndex(s => s.includes('25'));
    assert.notEqual(i, -1);
    const data = natale.spiegazioni[i];
    assert.match(data, /25/);
    assert.doesNotMatch(data, /\bit[aá]li/iu);
    assert.match(data, /crist|christ|chrét/iu);
  });
}
