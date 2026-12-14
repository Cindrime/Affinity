import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {manifesto} from '../strumenti/archivio_affinita.mjs';

// Le chiamate in blocco sono un solo viaggio verso lo storage.
// La preparazione dei dati è esclusa. Conta anche get/list dentro transazioni.
function misura(a) {
  let letture = 0;
  function osserva(st) {
    for (const metodo of ['get','list']) {
      const originale = st[metodo].bind(st);
      st[metodo] = (...args) => {
        letture++;
        return originale(...args);
      };
    }
    if (st.transaction) {
      const transazione = st.transaction.bind(st);
      st.transaction = fn => transazione(tx => {
        osserva(tx);
        return fn(tx);
      });
    }
  }
  osserva(a.U.ctx.storage);
  osserva(a.R.ctx.storage);
  return () => letture;
}

const percorsi = [
  'acc/config','lezioni','affinita/archivio',
  'enigmi','categorie','casi','casi-lingue','versione','evento','diario','daily',
  'daily/archivio','catalogo-modifiche','enigma-settimana','difficolta',
  'affinita/disponibilita','eventi','mappa','frase-del-giorno','parola-settimana',
  'modalita-settimana','enigma-consigliato','caso-settimana','novita',
  'consigli-caricamento','promemoria-ospite?partite=5','versione-minima?versione=1.0.0',
];

// Se una delle sette eccezioni migliora, abbassarne il tetto fino a tre.
// Nessuna nuova rotta può superare l'obiettivo senza far fallire il test.
const eccezioni = new Map(Object.entries({
  enigmi:[6,6], categorie:[5,5], daily:[13,12], 'enigma-settimana':[4,4],
  difficolta:[5,3], eventi:[4,2], mappa:[10,3],
}));

for (const nome of percorsi) {
  test('Letture GET /api/'+nome, async t => {
    t.mock.method(globalThis,'fetch',async()=>{throw Error('Rete disattivata')});
    const a = crea();
    await a.enigmi(4);
    if (nome === 'affinita/archivio') {
      const h = Buffer.from(JSON.stringify({contenuto:'01234567-12',vocabolario:'abc',righe:{a:1}}));
      const lunghezza = Buffer.alloc(4);
      lunghezza.writeUInt32LE(h.length);
      const dati = manifesto(Buffer.concat([lunghezza,h]),Buffer.from('esempio'));
      a.env.ASSETS.fetch = async () => Response.json(dati);
    }
    const conta = misura(a);
    for (const giro of ['prima','seconda']) {
      const inizio = conta();
      const r = await a.chiama('/api/'+nome);
      const n = conta()-inizio;
      assert.equal(r.status,200);
      const tetto = eccezioni.get(nome)?.[giro==='prima'?0:1] ?? 3;
      if (n>3) t.diagnostic(nome+' '+giro+' '+n+' letture, obiettivo 3');
      assert.ok(n<=tetto, nome+' '+giro+' '+n+' letture su '+tetto);
    }
  });
}
