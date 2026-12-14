import test from 'node:test';
import assert from 'node:assert/strict';
import manutenzione from '../eco/manutenzione.json' with {type:'json'};
import versione from '../eco/versione_minima.json' with {type:'json'};

const periodo={inizio:'2026-12-14T10:00',fine:'2026-12-14T11:00'};
test('Avvisi incompatibili: restano attivi gli avvisi salvati e i comandi admin',async t=>{
  const m={...manutenzione},v={...versione};
  t.after(()=>{Object.assign(manutenzione,m);Object.assign(versione,v);});
  Object.assign(manutenzione,{version:2,testi:null});
  delete versione.version;
  versione.testi={it:'sconosciuto'};
  const {perId}=await import('../eco/interruttori.js');
  const {rispostaManutenzione,pannelloManutenzione}=await import('../eco/manutenzione.js');
  const {versioneMinima}=await import('../eco/versione_minima.js');
  assert.deepEqual(perId.get('manutenzione').base,m);
  assert.deepEqual(perId.get('versione-minima').base,v);
  const dati=new Map();
  const st={get:k=>dati.get(k),put:(k,d)=>dati.set(k,d)};
  const richiesta=()=>rispostaManutenzione(new Request('https://x/',{headers:{'accept-language':'fr'}}),st,Date.parse(periodo.inizio+'Z'));
  const app=async()=> (await versioneMinima(new Request('https://x/api/versione-minima?versione=1.0.0'),st)).json();
  assert.equal((await richiesta()).status,204);
  assert.equal((await app()).aggiorna,false);
  dati.set('cfg:manutenzione',{version:1,attivo:true,...periodo});
  dati.set('cfg:versione-minima',{version:1,attivo:true,minima:'2.0.0'});
  const risposta=await richiesta();
  assert.equal(risposta.status,503);
  assert.equal((await risposta.json()).errore,m.testi.fr);
  assert.deepEqual((await app()).testi,v.testi);
  for(const [id,fn] of [['manutenzione',pannelloManutenzione],['versione-minima',versioneMinima]]){
    const req=new Request('https://x/api/admin/'+id+'?k=k',{method:'POST',headers:{origin:'https://x'},body:new URLSearchParams({minima:''})});
    assert.equal((await fn(req,st,'k')).status,303);
  }
  assert.equal((await richiesta()).status,204);
  assert.equal((await app()).aggiorna,false);
});

test('Versione numerica, sei lingue e parametri coerenti',async()=>{
  const {leggiAvviso}=await import('../eco/avvisi_versionati_5a.js');
  for(const [nome,d,config,errori] of [
    ['manutenzione',manutenzione,periodo,[{...periodo,fine:periodo.inizio},{...periodo,inizio:'2026-02-30T10:00'}]],
    ['versione_minima',versione,{minima:'1.2.3'},[{minima:'1.0'},{minima:'01.2.3'}]]
  ]){
    for(const x of [d,{...d,...config,attivo:true}]) assert.equal(leggiAvviso(nome,x,assert.fail),x);
    for(const x of [null,{},...[{version:undefined},{version:'1'},{version:2},{attivo:true},{attivo:0},
      {testi:{...d.testi,de:' '}},...errori].map(e=>({...d,...e}))]){
      const log=[];
      assert.deepEqual(leggiAvviso(nome,x,m=>log.push(m)),d);
      assert.deepEqual(log,[nome+'.json incompatibile']);
    }
  }
});
