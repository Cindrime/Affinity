import { test } from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';
import { enigmi } from '../eco/percorsi.js';
import { puntiVittoria } from '../eco/punti_lega.js';

const ora = Date.parse('2027-01-08T12:00Z');
const elenco = [...enigmi.values()];
async function prova(t) {
  t.mock.timers.enable({apis:['Date'],now:ora});
  const a=crea(), st=a.U.ctx.storage;
  const g=await a.giocatore('polare'), h=await a.giocatore('sirio');
  async function invia(utente, rotta, corpo) {
    const {status,j} = await a.chiama('/api/acc/'+rotta,{token:utente.token,corpo});
    assert.equal(status,200);
    return j;
  }
  const gara = (i, dati={}, chi=g) => invia(chi,'lega-partita',{
    partita:'gioco-'+i, quando:new Date().toISOString(), risolta:true,
    parola:elenco[i].parola, enigma:elenco[i].id, indizi:1, tentativi:1,
    secondi:12, elo:1020, ...dati,
  });
  const leggi = (tipo,chi=g) => invia(chi,'classifica',{tipo});
  const lega = () => invia(g,'lega',{});
  return {a,st,g,h,gara,leggi,lega};
}

test('Soglie di difficoltà, indizi, tentativi e Daily',()=>{
  let n=0;
  for(const [d,b] of Object.entries({unknown:0,easy:0,normal:2,hard:4,expert:6,legendary:8,mythic:10,impossible:12})){
    for(const [j,base] of [60,50,40,30,20].entries()){
      for(const [tent,bonus] of [[1,8],[2,5],[3,5],[4,2],[10,2],[11,0],[50,0]]){
        for(const daily of [false,true]){
          assert.equal(puntiVittoria(j+1,tent,d,daily),base+bonus+b+(daily?20:0));
          n++;
        }
      }
    }
  }
  assert.equal(n,560);
});

test('Quaranta rese immediate non consumano il limite. Una sconfitta reale si accredita una volta',async t=>{
  const {gara,leggi,lega}=await prova(t);
  for(let i=0;i<40;i++){
    const r=await gara(i,{risolta:false,secondi:i%2?0:12,tentativi:i%2?1:0});
    assert.deepEqual([r.contata,r.guadagno],[false,0]);
  }
  assert.equal((await leggi('mese')).mia,null);
  const copie=await Promise.all(Array.from({length:6},()=>gara(40,{risolta:false,secondi:3})));
  assert.equal(copie.filter(x=>x.contata).length,1);
  assert.equal((await leggi('settimana')).mia.valore,2);
  assert.equal((await lega()).membri[0].partite,1);
  for(let i=41;i<80;i++)assert.equal((await gara(i,{risolta:false})).guadagno,2);
  assert.equal((await gara(80)).contata,false);
  assert.equal((await leggi('mese')).mia.valore,80);
});

test('Il server usa il catalogo e scarta una risposta errata senza bruciare quella corretta',async t=>{
  const {gara,leggi}=await prova(t);
  const i=elenco.findIndex(e=>e.difficolta==='hard');
  assert.equal((await gara(i+1,{parola:elenco[i].parola})).contata,false);
  const esito=await gara(i,{difficolta:'impossible',modo:'daily',indizi:2,tentativi:3});
  assert.equal(esito.guadagno,79);
  assert.equal((await gara(i,{partita:'nuova'})).guadagno,0);
  assert.equal((await leggi('mese')).mia.valore,79);
});

test('Il cambio di periodo non riassegna punti alle vecchie richieste',async t=>{
  const {gara,leggi}=await prova(t);
  const quando=new Date().toISOString();
  assert.equal((await gara(3)).contata,true);
  t.mock.timers.setTime(Date.parse('2027-01-11T00:01Z'));
  assert.equal((await gara(3,{quando})).contata,false);
  assert.equal((await leggi('settimana')).mia,null);
  assert.equal((await gara(3,{partita:'nuovo-id'})).contata,true);
  t.mock.timers.setTime(Date.parse('2027-01-31T22:55Z'));
  const fineMese=new Date().toISOString();
  t.mock.timers.setTime(Date.parse('2027-01-31T23:01Z'));
  assert.equal((await gara(4,{quando:fineMese})).contata,false);
  assert.equal((await leggi('mese')).mia,null);
});

test('La posizione visibile cambia subito, anche con due invii concorrenti e cache legacy',async t=>{
  const {st,h,gara,leggi,lega}=await prova(t);
  await st.put('cache5a:classifica',{version:1,attivo:false,secondi:15});
  await gara(0,{},h);
  const ingresso=await gara(1,{risolta:false,elo:999});
  assert.deepEqual([ingresso.posizionePrima,ingresso.posizioneDopo],[null,2]);
  assert.equal((await leggi('livello')).mia.valore,999);
  assert.equal((await leggi('settimana')).mia.pos,2);
  assert.equal((await leggi('mese')).mia.valore,2);
  const [a,b]=await Promise.all([gara(2,{modo:'daily',elo:1031}),gara(3,{elo:1028,quando:new Date(ora-1000).toISOString()})]);
  const mossa=[a,b].find(r=>r.posizionePrima===2 && r.posizioneDopo===1);
  assert.ok(mossa);
  const previsti=2+a.guadagno+b.guadagno;
  assert.equal((await leggi('livello')).mia.valore,1031);
  for (const tipo of ['settimana','mese'])assert.deepEqual((await leggi(tipo)).mia,{pos:1,valore:previsti});
  const l=await lega();
  assert.equal(l.posizione,1);
  assert.equal(l.membri[0].punti,previsti);
});

test('Il podio esclude i profili nascosti e riprende dopo un errore senza duplicare le consegne',async t=>{
  const {a,st,g,h,lega,gara}=await prova(t);
  const assente=await a.giocatore('riservato');
  await st.put('u:'+assente.id,{...await st.get('u:'+assente.id),prova:true});
  await gara(0,{modo:'daily'},assente);
  assert.equal((await gara(1)).posizioneDopo,1);
  await gara(2,{risolta:false},h);
  assert.equal((await lega()).membri.length,2);
  t.mock.timers.setTime(Date.parse('2027-01-11T00:01Z'));
  const originale=a.U.regalo.bind(a.U);
  a.U.regalo=async(id,r)=>{if(id===h.id)throw Error('interruzione simulata');await originale(id,r)};
  await assert.rejects(a.U.chiudiLeghe(),/interruzione/);
  a.U.regalo=originale;
  await Promise.all([a.U.chiudiLeghe(),a.U.chiudiLeghe()]);
  const premi=async id=>((await st.get('r:'+id))||[]).filter(r=>r.oggetto?.startsWith('coppa_lega')).map(r=>r.oggetto);
  assert.deepEqual(await premi(g.id),['coppa_lega_oro']);
  assert.deepEqual(await premi(h.id),['coppa_lega_argento']);
  assert.deepEqual(await premi(assente.id),[]);
});

test('Per gli enigmi aggiunti al catalogo conta la difficoltà ricevuta dalla Raccolta',async t=>{
  const {a,gara}=await prova(t);
  await a.R.ctx.storage.put('q:000099009',{id:'aehtra-99009',stato:'ok',parola:'scogliera',
    difficolta:'expert',indizi:['a','b','c','d','e']});
  const r=await gara(1,{enigma:'aehtra-99009',parola:'scogliera',tentativi:50,difficolta:'easy'});
  assert.equal(r.guadagno,66);
});
