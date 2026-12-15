import {gestisciEccezioni} from '../eco/nomi6.js';
import worker from '../eco/worker_avventure.js';
import {annuncio} from '../eco/annuncio_5a.js';
import {avviso} from '../eco/manutenzione.js';
import {versioneMinima} from '../eco/versione_minima.js';
import {solaLettura} from '../eco/sola_lettura_5a.js';
import {allarme} from '../eco/allarme_errori_5a.js';
import {annuncio_5a,allarme_errori_5a} from '../eco/cataloghi_lotti_5a.js';

import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {perId} from '../eco/interruttori.js';
import {sezioniAggiuntive} from '../eco/sezioni_ripristino_5a.js';
import {lettura} from '../eco/cache_pubblica.js';
import {giorniSessione} from '../eco/durata_sessioni.js';
import {massimoClub} from '../eco/limite_club_5a.js';
import {limite_amici} from '../eco/limite_amici_5a.js';
import sessioni from '../eco/durata_sessioni.json' with {type:'json'};
import {cache_pubblica,limite_club_5a} from '../eco/cataloghi_lotti_5a.js';

const remota=id=>['cache5a-daily','allarme-errori'].includes(id);
function admin(a,sezione,conferma=sezione) {
  const url='https://x/api/admin/ripristino-regole?k='+a.env.AFFINITY_TOKEN;
  return a.U.fetch(new Request(url,sezione ? {method:'POST',headers:{origin:'https://x'},
    body:new URLSearchParams({sezione,conferma})} : {}));
}

test('Ogni pulsante agisce sulla sola configurazione prevista',async()=>{
  const a=crea(), st=a.U.ctx.storage;
  const pagina=await (await admin(a)).text();
  const dati={version:1,attivo:true,massimo:1,giorni:2};
  const archivio=id=>remota(id)?a.R.ctx.storage:st;
  await st.put('tentativi-recupero:utente',[123]);
  await st.put('badge6:utente',{partite:20});
  for(const [id,[,key]] of sezioniAggiuntive){
    assert.equal(pagina.split('name=sezione value="'+id+'"').length,2,id);
    if(!['durata-sessioni','eccezioni-nomi'].includes(id)){
      assert.equal(perId.get(id).chiave,key);
      assert.equal(perId.get(id).dove,remota(id)?'raccolta':'utenti');
    }
    await archivio(id).put(key,dati);
  }
  assert.equal(await giorniSessione(st),2);
  assert.equal(await massimoClub(st),1);
  assert.ok(await limite_amici(st,2,'it'));
  for(const [id,[,key]] of sezioniAggiuntive){
    assert.equal((await admin(a,id)).status,303,id);
    assert.equal(await archivio(id).get(key),undefined,id);
    for(const [altro,[,k]] of sezioniAggiuntive)
      if(altro!==id) assert.deepEqual(await archivio(altro).get(k),dati,altro);
    if(id==='durata-sessioni') assert.equal(await giorniSessione(st),sessioni.giorni);
    if(id==='limite-club') assert.equal(await massimoClub(st),limite_club_5a.massimo);
    if(id==='limite-amici') assert.equal(await limite_amici(st,2,'it'),null);
    await archivio(id).put(key,dati);
  }
  assert.deepEqual(await st.get('tentativi-recupero:utente'),[123]);
  assert.deepEqual(await st.get('badge6:utente'),{partite:20});
  assert.equal((await admin(a,'cfg:pagamenti')).status,400);
});

test('Le tre cache rileggono subito durata e stato di fabbrica',async()=>{
  const a=crea();
  for(const nome of ['daily','eventi','classifica']){
    const st=nome==='daily'?a.R.ctx.storage:a.U.ctx.storage;
    const apri=ora=>lettura(st,nome,'prova','oggi',ora);
    await st.put('cache5a:'+nome,{version:1,attivo:false,secondi:1});
    assert.equal(await apri(0),null);
    if(nome==='daily'){
      const r=await a.R.fetch(new Request('https://interno/invalida-daily-int',{
        method:'POST',headers:{'x-ripristina-sezione':'cache5a-daily',authorization:'Bearer errato'}}));
      assert.equal(r.status,403);
      assert.equal((await st.get('cache5a:daily')).attivo,false);
    }
    assert.equal((await admin(a,'cache5a-'+nome)).status,303);
    (await apri(0)).salva('ok');
    const fine=cache_pubblica.secondi*1000;
    assert.equal((await apri(fine-1)).valore,'ok');
    assert.equal((await apri(fine)).valore,undefined);
  }
});

test('Annuncio: senza conferma conserva i sei testi, con conferma torna alla base',async()=>{
  const a=crea(), st=a.U.ctx.storage, ora=Date.parse('2026-12-14T12:00Z');
  const testi=Object.fromEntries(Object.keys(annuncio_5a.testi).map(l=>[l,'Prova '+l]));
  const prima={version:1,attivo:true,dal:'2026-12-13',al:'2026-12-15',testi};
  await st.put('annuncio:v1',prima);
  const leggi=async()=> (await annuncio(new Request('https://x/api/annuncio'),st,a.env.AFFINITY_TOKEN,ora)).json();
  assert.deepEqual((await leggi()).annuncio.testi,testi);
  assert.match(await (await admin(a)).text(),/name="conferma" value="annuncio-giorno" required/);
  assert.equal((await admin(a,'annuncio-giorno','')).status,400);
  assert.deepEqual(await st.get('annuncio:v1'),prima);
  assert.equal((await admin(a,'annuncio-giorno')).status,303);
  assert.equal((await leggi()).annuncio,null);
  const req=new Request('https://x/api/admin/annuncio?k='+a.env.AFFINITY_TOKEN);
  const pagina=await (await annuncio(req,st,a.env.AFFINITY_TOKEN,ora)).text();
  for(const testo of Object.values(annuncio_5a.testi)) assert.ok(pagina.includes(testo));
});

test('Manutenzione, versione minima e sola lettura tornano inattive separatamente',async()=>{
  const a=crea(), st=a.U.ctx.storage, ora=Date.parse('2026-12-14T12:00Z');
  await st.put('cfg:manutenzione',{version:1,attivo:true,inizio:'2026-12-14T11:00',fine:'2026-12-14T13:00'});
  await st.put('cfg:versione-minima',{version:1,attivo:true,minima:'2.0.0'});
  await st.put('sola-lettura:v1',{version:1,attivo:true});
  const versione=async()=> (await versioneMinima(new Request('https://x/api/versione-minima?versione=1.0.0'),st,a.env.AFFINITY_TOKEN)).json();
  assert.ok(await avviso(st,ora));
  assert.equal((await admin(a,'manutenzione')).status,303);
  assert.equal(await avviso(st,ora),null);
  assert.equal((await versione()).aggiorna,true);
  assert.equal((await admin(a,'versione-minima')).status,303);
  assert.deepEqual(await versione(),{version:1,attivo:false,minima:null,aggiorna:false,obbligatoria:false,testi:null});
  assert.equal(await solaLettura(st),true);
  assert.equal((await admin(a,'sola-lettura')).status,303);
  assert.equal(await solaLettura(st),false);
});

test('Allarme errori: ripristino circoscritto alla configurazione, storico intatto',async()=>{
  const a=crea(), st=a.R.ctx.storage, ora=Date.now();
  const errori=Array(allarme_errori_5a.soglia+1).fill(ora);
  await st.put('ultimi-errori:v1',errori);
  await st.put('allarme-errori:v1',{version:1,attivo:true});
  const richiesta=(id,token)=>a.R.fetch(new Request('https://interno/invalida-daily-int',{
    method:'POST',headers:{'x-ripristina-sezione':id,authorization:'Bearer '+token}}));
  assert.equal((await richiesta('allarme-errori','errato')).status,403);
  assert.equal((await richiesta('ultimi-errori:v1',a.env.AFFINITY_TOKEN)).status,400);
  assert.equal(await allarme(st,ora),true);
  assert.equal((await admin(a,'allarme-errori')).status,303);
  assert.equal(await allarme(st,ora),false);
  assert.deepEqual(await st.get('ultimi-errori:v1'),errori);
});

test('Dal pannello in sola lettura passa solo lo spegnimento autorizzato',async()=>{
  const a=crea(), st=a.U.ctx.storage, origine='https://affinity.test';
  await st.put('sola-lettura:v1',{attivo:true});
  await st.put('cfg:manutenzione',{attivo:true});
  const invia=(sezioni,token=a.env.AFFINITY_TOKEN,origin=origine)=>{
    const body=new URLSearchParams(sezioni.map(id=>['sezione',id]));
    return worker.fetch(new Request(origine+'/api/admin/ripristino-regole?k='+token,{
      method:'POST',headers:{origin},body}),a.env,{waitUntil(){}});
  };
  assert.equal((await invia(['manutenzione'])).status,503);
  assert.equal((await invia(['sola-lettura','manutenzione'])).status,503);
  assert.equal((await invia(['sola-lettura'],'errato')).status,503);
  assert.equal((await invia(['sola-lettura'],a.env.AFFINITY_TOKEN,'https://altro.test')).status,503);
  assert.equal(await solaLettura(st),true);
  assert.equal((await invia(['sola-lettura'])).status,303);
  assert.equal(await solaLettura(st),false);
  assert.deepEqual(await st.get('cfg:manutenzione'),{attivo:true});
});

test('La conferma dell’annuncio non autorizza il ripristino dei nomi',async()=>{
  const a=crea(), st=a.U.ctx.storage;
  const elenco=async()=> (await gestisciEccezioni(st,new Request('https://x/',{
    headers:{'x-admin':a.env.AFFINITY_TOKEN}}),null,a.env.AFFINITY_TOKEN)).json();
  const dati={version:1,nomi:['nome prova']};
  await st.put('config:eccezioni-nomi',dati);
  assert.equal((await admin(a,'eccezioni-nomi','annuncio-giorno')).status,400);
  assert.deepEqual(await elenco(),dati);
  assert.equal((await admin(a,'eccezioni-nomi')).status,303);
  assert.deepEqual(await elenco(),{version:1,nomi:[]});
});
