import test from 'node:test';
import assert from 'node:assert/strict';
import {crea,storage} from './ambiente.mjs';
import {Aspetto} from '../eco/aspetto.js';
import base from '../eco/sola_lettura_5a.json' with {type:'json'};

const chiave = 'sola-lettura:v1';
test('venti consultazioni non modificano gli account, anche con dati da aggiornare',async()=>{
  const a = crea({APPLE_IAP_KEY_ID:'test',APPLE_IAP_ISSUER_ID:'test',APPLE_IAP_PRIVATE_KEY:'test',
    APPLE_BUNDLE_ID:'test',APPLE_FETCH:async()=>{throw Error('Nessuna verifica esterna attesa')}});
  const {token,id} = await a.giocatore('luna');
  const st = a.U.ctx.storage;
  const utente = await st.get('u:'+id);
  delete utente.codice;
  await st.put('u:'+id,utente);
  await st.put('plus:'+id,{originale:'test',scade:a.U.adesso()-1,controllato:0});
  await st.put(chiave,{attivo:true});
  const prima = structuredClone(st.mem);
  const percorsi = ['io','classifica','profilo-pubblico?nick=luna','amici','regali','sfide','inviti',
    'club-cerca','economia','prodotti','proposte','email-stato','attivita-amici','espansioni',
    'pubblicita-regole','aethra-stato','premio-circuito','percorso','nick','eta'];
  for (const via of percorsi) {
    const r = await a.chiama('/api/acc/'+via,{token});
    assert.equal(r.status,200,via);
    assert.deepEqual(st.mem,prima,via);
  }
  await st.put(chiave,{attivo:false});
  assert.ok((await a.chiama('/api/acc/inviti',{token})).j.codice);
  await a.chiama('/api/acc/club-cerca',{token});
  assert.equal((await st.list({prefix:'clChiusa:'})).size,1);
});

test('il servizio account rifiuta modifiche interne anche senza il filtro HTTP esterno', async()=>{
  const a = crea(), {token} = await a.giocatore('luna'), st = a.U.ctx.storage;
  await st.put(chiave,{attivo:true});
  const prima = structuredClone(st.mem);
  for (const [lingua,errore] of Object.entries(base.testi)) {
    const r = await a.U.fetch(new Request('https://x/api/acc/salva',{method:'POST',
      headers:{authorization:'Bearer '+token},body:JSON.stringify({lingua,dati:{n:9}})}));
    assert.equal(r.status,503);
    assert.deepEqual(await r.json(),{errore,solaLettura:true});
  }
  assert.deepEqual(st.mem,prima);
});

test('solo un amministratore può riaprire le scritture dal pannello',async()=>{
  const d = new Aspetto({storage:storage()},{});
  const a = crea({ASPETTO:{idFromName:()=>1,get:()=>d}});
  const admin = await a.giocatore('capo',{admin:true}), g = await a.giocatore('luna');
  const cambia = (token,acceso,id='sola-lettura')=>a.chiama('/api/gestione/interruttori',{token,corpo:{id,acceso}});
  assert.equal((await cambia(admin.token,true)).status,200);
  assert.equal((await cambia(g.token,false)).status,403);
  assert.equal((await cambia(admin.token,false,'sfida-diretta')).status,503);
  assert.equal((await cambia(admin.token,false)).status,200);
  assert.equal((await a.chiama('/api/acc/salva',{token:g.token,corpo:{dati:{n:7}}})).status,200);
});
