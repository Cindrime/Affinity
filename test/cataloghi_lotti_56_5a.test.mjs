import test from 'node:test';
import assert from 'node:assert/strict';
import {leggiCatalogo} from '../eco/formati_lotti_56_5a.js';
import saluto from '../eco/benvenuto_posta_5a.json' with {type:'json'};
import serie from '../eco/serie_rischio_5a.json' with {type:'json'};
import sfide from '../eco/sfide_giorno_5a.json' with {type:'json'};

const cataloghi={benvenuto_posta_5a:saluto,serie_rischio_5a:serie,sfide_giorno_5a:sfide};

function rifiuta(nome,dati) {
  const log=[];
  assert.equal(leggiCatalogo(nome,dati,(...args)=>log.push(args)),null);
  assert.deepEqual(log,[[nome+'.json incompatibile']]);
}

test('I tre cataloghi reali passano invariati, versioni errate e dati incompleti no',()=>{
  for(const [nome,d] of Object.entries(cataloghi)){
    assert.equal(leggiCatalogo(nome,d),d);
    for(const versione of [null,undefined,2,'1',true]) rifiuta(nome,{...d,version:versione});
    for(const v of [null,{},[],{version:1}]) rifiuta(nome,v);
  }
  rifiuta('benvenuto_posta_5a',{...saluto,benvenuto:{...saluto.benvenuto,de:' '}});
  rifiuta('serie_rischio_5a',{...serie,testi:{it:'privato'}});
  for(const oraRoma of [-1,24,'20',1.5]) rifiuta('serie_rischio_5a',{...serie,oraRoma});
});

test('Le sfide richiedono sei lingue e 60 anagrammi distinti e risolvibili',()=>{
  for(const modifica of [
    d=>d.lingue.reverse(), d=>d.istruzioni.pop(), d=>d.parole.pop(),
    d=>d.parole[0].pop(), d=>d.parole[0][2]=d.parole[1][2],
    d=>d.parole[0][0]='see', d=>d.parole[0][5]='x'.repeat(65),d=>d.parole[0][1]=null
  ]) {
    const copia=structuredClone(sfide);
    modifica(copia);
    rifiuta('sfide_giorno_5a',copia);
  }
});

test('Con versione futura nessun accesso alla posta o al registro monete',async t=>{
  // Solo la copia in memoria di questo processo di test, prima di importare i lettori.
  for(const d of Object.values(cataloghi)){
    const prima=d.version;
    t.after(()=>{d.version=prima;});
    d.version=2;
  }
  const {sfidaGiorno}=await import('../eco/sfide_giorno_5a.js');
  const {serieRischio}=await import('../eco/serie_rischio_5a.js');
  const {benvenuto}=await import('../eco/benvenuto_posta_5a.js');
  const st={transaction(){assert.fail('transazione inattesa');}};
  const ora=Date.UTC(2026,11,13,21);
  await benvenuto(st,'id',ora);
  await serieRischio(st,'id',ora);
  for(const metodo of ['GET','POST']){
    const r=await sfidaGiorno({st,uid:'id',ora},metodo,{},'it');
    assert.equal(r.status,503);
    assert.equal(r.headers.get('cache-control'),'no-store');
  }
});
