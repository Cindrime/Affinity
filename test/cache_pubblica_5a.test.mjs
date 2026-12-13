import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import worker from '../eco/worker_avventure.js';
import {lettura,invalida} from '../eco/cache_pubblica.js';

const origine = 'https://affinity.test';
const admin = nome => '/api/admin/cache/'+nome+'?k=segreto-di-prova';
function post(a,path,fields,origin=origine) {
  return worker.fetch(new Request(origine+path,{
    method:'POST',headers:{origin},body:new URLSearchParams(fields)
  }),a.env,{waitUntil(){}});
}
async function imposta(a,nome,attivo='1',secondi=5) {
  assert.equal((await post(a,admin(nome),{attivo,secondi})).status,303);
}

test('configurazione separata per rotta, accesa in origine, accesso e durata controllati', async()=>{
  const a=crea();
  for (const nome of ['daily','eventi','classifica']) {
    const path=admin(nome);
    assert.equal((await a.chiama(path.split('?')[0])).status,403);
    assert.equal((await a.chiama(path+'&json')).j.attivo,true);
    assert.equal((await post(a,path,{attivo:1,secondi:10},'https://altro.test')).status,403);
    for (const secondi of [0,1.5,61,'abc'])
      assert.equal((await post(a,path,{attivo:1,secondi})).status,400);
    await imposta(a,nome);
    assert.deepEqual((await a.chiama(path+'&json')).j,{version:1,attivo:true,secondi:5});
  }
});

test('Daily distinto per lingua, scadenza esatta e spegnimento immediato',async t=>{
  const ora=Date.parse('2026-12-13T12:00:00Z');
  t.mock.timers.enable({apis:['Date'],now:ora});
  const a=crea(), st=a.R.ctx.storage;
  const indizi=['uno','due','tre','quattro','cinque'];
  const lingue=Object.fromEntries(['it','en','es','pt','fr','de'].map(l=>[l,{accettate:['rosa'],indizi}]));
  await st.put('dy:2026-12-13','aehtra-1');
  const scrivi=parola=>st.put('q:000000001',{id:'aehtra-1',stato:'ok',indizi,lingue,parola,spiegazioni:[]});
  const leggi=async lingua=>(await a.chiama('/api/daily?lingua='+lingua)).j;
  await scrivi('rosa');
  await imposta(a,'daily');
  assert.equal((await leggi('it')).enigma.parola,'rosa');
  await scrivi('viola');
  t.mock.timers.setTime(ora+4999);
  assert.equal((await leggi('it')).enigma.parola,'rosa');
  assert.equal((await leggi('en')).temaSettimana.lingua,'en');
  t.mock.timers.setTime(ora+5000);
  assert.equal((await leggi('it')).enigma.parola,'viola');
  await imposta(a,'daily','0');
  await scrivi('giglio');
  assert.equal((await leggi('it')).enigma.parola,'giglio');
});

test('calendario aggiornato dopo modifica admin e mezzanotte di Roma',async()=>{
  const a=crea();
  a.orologio.ora=Date.parse('2027-08-15T21:59:59Z');
  await imposta(a,'eventi');
  const eventi=async()=>(await a.chiama('/api/eventi')).j.eventi;
  const modifica=async azione=>assert.equal((await post(a,'/api/admin/eventi?k=segreto-di-prova',
    {azione,id:'notte-stelle',attivo:1})).status,303);
  await modifica('calendario');
  assert.deepEqual(await eventi(),[]);
  await modifica('stato');
  assert.equal((await eventi())[0].id,'notte-stelle');
  a.orologio.ora+=1000;
  assert.deepEqual(await eventi(),[]);
});

test('classifica condivisa solo prima dei filtri personali, invalidazione anche in volo',async()=>{
  const a=crea(), st=a.U.ctx.storage;
  const x=await a.giocatore('Orione'), y=await a.giocatore('Sirio');
  await st.put('el:'+x.id,1200);
  await st.put('el:'+y.id,1100);
  await imposta(a,'classifica');
  const leggi=async(token,ambito)=>(await a.chiama('/api/acc/classifica',{token,corpo:{tipo:'livello',ambito}})).j;
  assert.equal((await leggi(x.token)).mia.pos,1);
  await st.put('el:'+y.id,1500);
  assert.equal((await leggi(y.token)).mia.pos,2);
  assert.equal((await leggi(y.token,'amici')).totale,1);
  const vecchia=await lettura(st,'classifica','livello','oggi',0);
  invalida(st,'classifica');
  vecchia.salva([]);
  assert.equal((await lettura(st,'classifica','livello','oggi',1)).valore,undefined);
  assert.equal((await leggi(y.token)).mia.pos,1);
});

test('classifica spenta: restano i 60 secondi originali, senza riuso al cambio configurazione',async t=>{
  const ora=Date.parse('2026-12-13T11:00:00Z');
  t.mock.timers.enable({apis:['Date'],now:ora});
  const a=crea(), st=a.U.ctx.storage;
  const {id,token}=await a.giocatore('Vega');
  await imposta(a,'classifica','0');
  const punti=async()=>(await a.chiama('/api/acc/classifica',{token,corpo:{tipo:'livello'}})).j.mia.valore;
  await st.put('el:'+id,1200);
  assert.equal(await punti(),1200);
  await st.put('el:'+id,1300);
  t.mock.timers.setTime(ora+59000);
  assert.equal(await punti(),1200);
  t.mock.timers.setTime(ora+60000);
  assert.equal(await punti(),1300);
  await imposta(a,'classifica');
  await st.put('el:'+id,1400);
  assert.equal(await punti(),1400);
  await imposta(a,'classifica','0');
  assert.equal(await punti(),1400);
});

test('un ripristino svuota Daily e classifica anche con letture in volo',async()=>{
  const a=crea();
  const coppie=[[a.R,'daily'],[a.U,'classifica'],[a.U,'eventi']];
  const apri=([do_,nome])=>lettura(do_.ctx.storage,nome,'chiave','oggi',100);
  const slot=await Promise.all(coppie.map(apri));
  slot.forEach(s=>s.salva('prima'));
  const path='/api/admin/ripristino-regole?k=segreto-di-prova';
  assert.equal((await post(a,path,{sezione:'badge'},'https://altro.test')).status,403);
  for (const c of coppie) assert.equal((await apri(c)).valore,'prima');
  assert.equal((await post(a,path,{sezione:'badge'})).status,303);
  slot.forEach(s=>s.salva('in ritardo'));
  for (const c of coppie) assert.equal((await apri(c)).valore,undefined);
  await a.U.ctx.storage.put('cfg:reset-regole:v1',{attivo:false});
  assert.equal((await post(a,path,{sezione:'badge'})).status,404);
});

test('classifica con profili in gruppi, blocchi immediati e stessa risposta',async()=>{
  const a=crea(), st=a.U.ctx.storage, {token}=await a.giocatore('Cielo');
  for(let i=0;i<120;i++){
    const id='finto'+i;
    await st.put('u:'+id,{id,nick:id,bloccato:i%12===0});
    await st.put('el:'+id,i);
  }
  const leggi=async()=>(await a.chiama('/api/acc/classifica',{token,corpo:{tipo:'livello'}})).j.classifica;
  await imposta(a,'classifica','0');
  const prima=await leggi();
  assert.equal(prima.length,100);
  await imposta(a,'classifica');
  assert.deepEqual(await leggi(),prima);
  await st.put('u:finto119',{id:'finto119',nick:'finto119',bloccato:true});
  const dopo=await leggi();
  assert.equal(dopo.length,100);
  assert.ok(!dopo.some(x=>x.nick==='finto119'));
});
