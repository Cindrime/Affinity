import test from 'node:test';
import assert from 'node:assert/strict';
import {leggiRegolaApi} from '../eco/regole_api_5a.js';
import durata_sessioni from '../eco/durata_sessioni.json' with {type:'json'};
import dimensione_corpo from '../eco/dimensione_corpo.json' with {type:'json'};
import lunghezze from '../eco/lunghezze.json' with {type:'json'};
import interruttori_pubblici from '../eco/interruttori_pubblici.json' with {type:'json'};

test('Versione numerica, soglie, campi obbligatori ed elenco pubblico chiuso',()=>{
  const {rotte}=lunghezze;
  const {funzioni}=interruttori_pubblici;
  const errori={
    durata_sessioni:[0,31,1.5,'7'].map(giorni=>({giorni})),
    dimensione_corpo:[0,-1,1.5,'4',2**53].map(massimoByte=>({massimoByte})),
    lunghezze:[null,{}, {...rotte,profilo:{nome:24}}, {...rotte,parere:{testo:0}}].map(rotte=>({rotte})),
    interruttori_pubblici:[null,[],funzioni.slice(1),[funzioni[1],...funzioni.slice(1)],
      ['funzioni.privata',...funzioni.slice(1)]].map(funzioni=>({funzioni}))
  };
  for(const [nome,d] of Object.entries({durata_sessioni,dimensione_corpo,lunghezze,interruttori_pubblici})){
    assert.equal(leggiRegolaApi(nome,d,assert.fail),d);
    for(const x of [null,{},...[{version:undefined},{version:'1'},{version:2},...errori[nome]].map(e=>({...d,...e}))]){
      const log=[];
      assert.deepEqual(leggiRegolaApi(nome,x,m=>log.push(m)),d===interruttori_pubblici?null:d);
      assert.deepEqual(log,[nome+'.json incompatibile']);
    }
  }
});

test('File incompatibili al caricamento: limiti conservati e nessuna funzione esposta',async t=>{
  for(const d of [durata_sessioni,dimensione_corpo,lunghezze,interruttori_pubblici]){
    const copia={...d};
    t.after(()=>Object.assign(d,copia));
    delete d.version;
  }
  durata_sessioni.giorni=300;
  dimensione_corpo.massimoByte=9999999;
  lunghezze.rotte={};
  interruttori_pubblici.funzioni=['funzioni.privata'];
  const {giorniSessione}=await import('../eco/durata_sessioni.js');
  assert.equal(await giorniSessione({get:()=>null}),30);
  assert.equal(await giorniSessione({get:()=>({version:1,giorni:7})}),7);
  const {controllaLunghezze}=await import('../eco/lunghezze.js');
  assert.equal(controllaLunghezze('profilo',{nick:'a'.repeat(17)}).massimo,16);
  const {controllaCorpo}=await import('../eco/dimensione_corpo.js');
  const req=new Request('https://x/api/acc/profilo',{method:'POST',headers:{'content-length':'4194305'},body:'a'});
  assert.equal((await controllaCorpo(req)).status,413);
  const {interruttori}=await import('../eco/interruttori_pubblici.js');
  let letto=false;
  const r=await interruttori({method:'GET'},null,{get ASPETTO(){letto=true;}},0);
  assert.equal(letto,false);
  assert.equal(r.status,503);
  assert.deepEqual(await r.json(),{version:1,errore:'indisponibile'});
  assert.equal((await interruttori({method:'POST'})).status,405);
});
