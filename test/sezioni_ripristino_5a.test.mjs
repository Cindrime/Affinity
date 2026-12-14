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

function admin(a,sezione) {
  const url='https://x/api/admin/ripristino-regole?k='+a.env.AFFINITY_TOKEN;
  return a.U.fetch(new Request(url,sezione ? {method:'POST',headers:{origin:'https://x'},
    body:new URLSearchParams({sezione})} : {}));
}

test('Ogni pulsante agisce sulla sola configurazione prevista',async()=>{
  const a=crea(), st=a.U.ctx.storage;
  const pagina=await (await admin(a)).text();
  const dati={version:1,attivo:true,massimo:1,giorni:2};
  const archivio=id=>id==='cache5a-daily'?a.R.ctx.storage:st;
  await st.put('tentativi-recupero:utente',[123]);
  await st.put('badge6:utente',{partite:20});
  for(const [id,[,key]] of sezioniAggiuntive){
    assert.equal(pagina.split('value="'+id+'"').length,2,id);
    if(id!=='durata-sessioni'){
      assert.equal(perId.get(id).chiave,key);
      assert.equal(perId.get(id).dove,id==='cache5a-daily'?'raccolta':'utenti');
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
        method:'POST',headers:{'x-ripristina-cache-daily':'errato'}}));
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
