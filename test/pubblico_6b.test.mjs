import test from 'node:test';
import assert from 'node:assert/strict';
import {Aspetto} from '../eco/aspetto.js';
import {crea,storage} from './ambiente.mjs';
import worker from '../eco/worker_avventure.js';

const percorsi=['/api/enigmi','/api/categorie','/api/casi','/api/casi-lingue',
  '/api/mappa','/api/mappa/parola?p=luna','/a/demo123','/api/versione','/api/evento','/api/diario','/api/daily','/api/daily/archivio',
  '/api/catalogo-modifiche','/api/enigma-settimana','/api/difficolta',
  '/api/affinita/disponibilita','/api/aspetto','/e/aehtra-1','/.well-known/apple-app-site-association'];

function riservato(testo,privati) {
  return /"(?:email|token|password|uid|utenteId|sessione|idInterno|accessToken|refreshToken)"\s*:|[\w.+-]+@[\w.-]+\.[a-z]{2,}/i.test(testo)
    || privati.some(x=>testo.includes(x));
}

test('Filtro · riconosce campi annidati e valori privati, accetta ID del catalogo',()=>{
  for(const s of ['{"a":[{"uid":"1"}]}','prova@example.org','{"x":"riservato"}','{"token":"abc"}'])
    assert.ok(riservato(s,['riservato']));
  assert.equal(riservato('{"id":"aehtra-1"}',[]),false);
});

test('Letture pubbliche · nessun dato del giocatore di prova',async t=>{
  const aspetto=new Aspetto({storage:storage()},{});
  const a=crea({ASPETTO:{idFromName:()=>1,get:()=>aspetto}});
  const g=await a.giocatore('fittizio');
  await a.enigmi(4);
  await a.R.ctx.storage.put('m:luna',{s:true,c:3,chi:'demo',f:true,t:{luce:1}});
  a.env.ASSETS.fetch=async()=>Response.json({tassonomia:{},casi:[]});
  for(const p of percorsi) await t.test(p,async()=>{
    const r=await worker.fetch(new Request('https://example.org'+p),a.env,{waitUntil(){}});
    assert.equal(r.status,200);
    const testo=await r.text();
    assert.ok(testo.length>0);
    assert.equal(riservato(testo,[g.id,g.token,a.env.AFFINITY_TOKEN]),false);
  });
});

test('Dati pubblici · motori e percentuali non includono riferimenti al profilo',async()=>{
  const {readFile}=await import('node:fs/promises');
  const a=crea();
  const g=await a.giocatore('esempio');
  a.env.ASSETS.fetch=async req=>{
    const p=new URL(req.url).pathname;
    assert.ok(p.startsWith('/apps/gioco/assets/dati/')||p.startsWith('/data/'));
    return new Response(await readFile(new URL('..'+p,import.meta.url)));
  };
  const parti=['en','es','de','fr','pt'].flatMap(l=>['vocabolario.txt','vettori.bin'].map(f=>'/api/motore/'+l+'/'+f));
  for(const p of [...parti,'/api/affinita/riga?parola=candela']){
    const r=await worker.fetch(new Request('https://example.org'+p),a.env,{waitUntil(){}});
    assert.equal(r.status,200,p);
    const bytes=Buffer.from(await r.arrayBuffer());
    assert.ok(bytes.length>0);
    for(const privato of [g.id,g.token,'esempio@prova.it',a.env.AFFINITY_TOKEN]) assert.ok(!bytes.includes(privato),p);
  }
});

test('Contatori pubblici · le conferme non ripetono i dati inviati',async()=>{
  const a=crea();
  for(const [p,corpo] of [
    ['/api/daily/esito',{dispositivo:'demo-telefono',enigma:'gen-catalogo',risolta:true,indizi:2,tentativi:4,secondi:60}],
    ['/api/errore',{messaggio:'esempio',stack:'demo-telefono'}],
    ['/api/uso',{voci:[['solo',1]]}],
    ['/api/fb/eventi',[{tipo:'avvio',primo:true,dispositivo:'demo-telefono'}]],
    ['/api/imbuto/link',{cosa:'web'}]
  ]){
    const r=await a.chiama(p,{corpo});
    assert.equal(r.status,200);
    assert.ok(r.j);
    assert.equal(riservato(JSON.stringify(r.j),['demo-telefono',a.env.AFFINITY_TOKEN]),false);
  }
});
