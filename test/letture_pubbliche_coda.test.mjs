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

// Se una delle cinque eccezioni migliora, abbassarne il tetto fino a tre.
// Nessuna nuova rotta può superare l'obiettivo senza far fallire il test.
const eccezioni = new Map(Object.entries({
  enigmi:[6,6], categorie:[5,5], daily:[7,6],
  difficolta:[5,3], eventi:[4,2],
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

test('Mappa: sette giorni distinti, soglia in cache e progresso sempre aggiornato', async t => {
  t.mock.timers.enable({apis:['Date'], now:Date.UTC(2026,11,14,12)});
  const a=crea(), st=a.R.ctx.storage;
  const utenti=Array.from({length:19},(_,i)=>String(i));
  await st.put({
    'st:2026-12-14':{g:utenti},
    'st:2026-12-08':{g:['0','19']},
    'st:2026-12-07':{g:Array.from({length:110},(_,i)=>String(i))},
    'mw:2026-51':7, 'm:prova':{c:2},
  });
  const conta=misura(a);
  for(const trovate of [7,8]){
    const prima=conta();
    const r=await a.chiama('/api/mappa');
    assert.equal(r.j.soglia,3);
    assert.deepEqual(r.j.parole.prova,{c:2});
    assert.equal(r.j.settimana.trovate,trovate);
    assert.ok(conta()-prima<=3);
    await st.put('mw:2026-51',8);
    await st.delete('st:2026-12-08');
  }
  t.mock.timers.tick(600001);
  assert.equal((await a.chiama('/api/mappa')).j.soglia,2);
});

test('Enigma settimanale, voti e scarto degli usati oltre il primo gruppo', async () => {
  const a=crea(), st=a.R.ctx.storage;
  for(let i=0;i<129;i++){
    await st.put('q:'+String(i).padStart(9,'0'),{id:String(i),origine:'giocatore',stato:'ok'});
  }
  await st.put({'ev:0':{id:'0',tsu:9},'ev:128':{id:'128',tsu:4},'esUsato:0':'precedente'});
  const conta=misura(a);
  const leggi=async()=> (await a.chiama('/api/enigma-settimana')).j.enigma;
  assert.equal((await leggi()).id,'128');
  assert.ok(conta()<=6);
  const prima=conta();
  assert.equal((await leggi()).id,'128');
  assert.ok(conta()-prima<=2);
});
