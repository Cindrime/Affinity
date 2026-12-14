import {test} from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

const contratti={
  'enigmi':'enigmi n scartati totale',
  'categorie':'conteggi parole proposte senzaCategoria tassonomia',
  'casi':'casi',
  'casi-lingue':'casi file salvate',
  'versione':'versione',
  'evento':'evento',
  'diario':'lingua linguaDa pagine questa',
  'daily':'enigma giorno temaSettimana',
  'daily/archivio':'giorni oggi',
  'catalogo-modifiche':'corretti portate sospesi tolti',
  'enigma-settimana':'enigma',
  'difficolta':'parole partenza quando',
  'affinita/disponibilita':'privata',
  'eventi':'eventi versione',
  'mappa':'parole settimana soglia',
};

for(const [nome,campi] of Object.entries(contratti)){
  test('Contratto GET /api/'+nome, async t=>{
    t.mock.method(globalThis,'fetch',async()=>{throw Error('Rete disattivata')});
    const a=crea();
    await a.enigmi(4);
    const r=await a.chiama('/api/'+nome);
    assert.equal(r.status,200);
    assert.deepEqual(Object.keys(r.j).sort(),campi.split(' '));
  });
}

const disattivato = {version:1,attivo:false};
const nuove = [
  ['frase-del-giorno','cfg:frase-giorno:v1','frase giorno lingua',{errore:'non_trovato'},404],
  ['parola-settimana','cfg:parola-settimana','attivo dal lingua parola version',disattivato],
  ['modalita-settimana','cfg:modalita-settimana','attivo dal lingua modalita testo version',disattivato],
  ['enigma-consigliato','cfg:enigma-consigliato','attivo giorno id version',disattivato],
  ['caso-settimana','caso-settimana:v1','caso',{caso:null}],
  ['novita','novita-app:v1','novita',{novita:[]}],
  ['consigli-caricamento','consigli-caricamento:v1','consigli',{consigli:[]}],
  ['promemoria-ospite?partite=5','promemoria-ospite:v1','promemoria',{promemoria:null}],
  ['versione-minima?versione=1.0.0','cfg:versione-minima','aggiorna attivo minima obbligatoria testi version',
    {...disattivato,minima:null,aggiorna:false,obbligatoria:false,testi:null}],
];

for (const [nome,chiave,campi,spento,status=200] of nuove) {
  test('Contratto GET /api/'+nome+' con interruttore acceso e spento', async t => {
    t.mock.method(globalThis,'fetch',async()=>{throw Error('Rete disattivata')});
    const a=crea();
    const cfg={version:1,attivo:true};
    if (chiave==='cfg:versione-minima') cfg.minima='2.0.0';
    await a.U.ctx.storage.put(chiave,cfg);
    const prima=await a.chiama('/api/'+nome);
    assert.equal(prima.status,200);
    assert.deepEqual(Object.keys(prima.j).sort(),campi.split(' '));
    if ('attivo' in prima.j) assert.equal(prima.j.attivo,true);
    await a.U.ctx.storage.put(chiave,{...cfg,attivo:false});
    const dopo=await a.chiama('/api/'+nome);
    assert.equal(dopo.status,status);
    assert.deepEqual(dopo.j,spento);
  });
}
