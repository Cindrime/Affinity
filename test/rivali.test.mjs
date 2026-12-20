import test from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {crea} from './ambiente.mjs';
import {enigmi,percorsi} from '../eco/percorsi.js';
import {leggiRivali} from '../eco/rivali.js';

// Per i giocatori i rivali simulati sono avversari come gli altri: niente etichette nelle risposte.
const nickRivali=async st=>new Set((await leggiRivali(st,{conArchiviati:true})).map(p=>p.nick));
const rivaleDi=async(st,codice)=>(await st.get('dl:'+codice)).b?.rivale;
const nascosto=j=>assert.doesNotMatch(JSON.stringify(j),/simulat|"bot":|"rivale":"|"bio":|Rivale del circuito/);

const api=(a,u,rotta,corpo)=>a.chiama('/api/acc/'+rotta,{token:u.token,corpo});
async function attendi(st,codice) {
  const d=await st.get('dl:'+codice);
  d.t-=6500;
  await st.put('dl:'+codice,d);
}
function assets(a) {
  a.env.ASSETS={fetch:async r=>new Response(await readFile(new URL('..'+new URL(r.url).pathname,import.meta.url)))};
}

test('la coda preferisce gli umani, rispetta annullamento e separazione della Classificata',async()=>{
  const a=crea(), st=a.U.ctx.storage, uno=await a.giocatore('CieloUno'), due=await a.giocatore('CieloDue');
  const cerca=async (u,rotta='duello-classica-cerca')=>(await api(a,u,rotta,{})).j.duello;
  const stato=async (codice)=>(await api(a,uno,'duello-stato',{codice})).j.duello;
  const d=await cerca(uno);
  assert.equal((await stato(d.codice)).avversario,null);
  await attendi(st,d.codice);
  assert.equal((await cerca(due)).codice,d.codice);
  assert.equal((await stato(d.codice)).avversario.nick,due.nick.toLowerCase());
  const c=await cerca(uno);
  await api(a,uno,'duello-annulla',{codice:c.codice});
  await attendi(st,c.codice);
  assert.equal((await stato(c.codice)).avversario,null);
  const r=await cerca(uno,'duello-cerca');
  await attendi(st,r.codice);
  nascosto(await stato(r.codice));
  assert.ok(await rivaleDi(st,r.codice));
});

test('dieci soluzioni classiche verificate contro i rivali aprono la Classificata una sola volta',async()=>{
  const a=crea(), st=a.U.ctx.storage, u=await a.giocatore('Astrale');
  await st.put('percorso:'+u.id,{solo:percorsi.solo,vittorie:0});
  await st.put('cfg:eco',{scritture:true});
  assert.equal((await api(a,u,'duello-cerca',{})).status,403);
  let precedente;
  for (let i=0;i<10;i++) {
    const id=percorsi.classica[i];
    const {codice}= (await api(a,u,'duello-classica-cerca',{enigma:id})).j.duello;
    await attendi(st,codice);
    const d=(await api(a,u,'duello-stato',{codice})).j.duello;
    nascosto(d);
    const rivale=await rivaleDi(st,codice);
    assert.ok(rivale);
    assert.notEqual(rivale,precedente);
    precedente=rivale;
    assert.equal(d.passiRivale,undefined);
    assert.equal((await api(a,u,'duello-mossa',{codice,risolta:true,parola:'erratissima'})).j.duello.vincitore,'');
    const m={codice,risolta:true,parola:enigmi.get(id).parola,tentativi:2};
    for (const r of await Promise.all([api(a,u,'duello-mossa',m),api(a,u,'duello-mossa',m)])) {
      assert.equal(r.j.duello.vincitore,u.nick.toLowerCase());
    }
    assert.equal((await api(a,u,'percorso')).j.vittorie,i+1);
  }
  assert.equal((await api(a,u,'duello-cerca',{})).status,200);
  assert.equal(await st.get('de:'+u.id),undefined);
  const movimenti=await st.list({prefix:'mv:'+u.id+':'});
  assert.equal([...movimenti.values()].filter(m=>m.tipo==='classica').length,10);
  assert.equal((await st.list({prefix:'mv:bot:'})).size,0);
});

test('la taratura richiede il ruolo admin, isola i profili e respinge un salvataggio obsoleto',async()=>{
  const a=crea(), u=await a.giocatore('Viola'), admin=await a.giocatore('Curatore',{admin:true});
  const priv='rivali-calibra';
  assert.equal((await api(a,u,priv)).status,403);
  const originali=(await api(a,admin,priv)).j.rivali;
  const prof=originali[0];
  const richiesta={...prof,ritmo:23,precisione:17,pazienza:5,curiosita:80,revisione:0};
  assert.equal((await api(a,u,priv,richiesta)).status,403);
  const salvati=(await api(a,admin,priv,richiesta)).j.rivali;
  assert.equal(salvati[0].ritmo,23);
  assert.equal(salvati[0].revisione,1);
  assert.deepEqual(salvati.slice(1),originali.slice(1));
  assert.equal((await api(a,admin,priv,richiesta)).status,409);
  assert.ok((await api(a,admin,priv,{...richiesta,ritmo:-2,revisione:1})).status>=400);
  assert.equal((await api(a,u,'rivali-circuito')).status,403);
  const elenco=(await api(a,admin,'rivali-circuito')).j.rivali;
  assert.equal(elenco.length,24);
  assert.equal(new Set(elenco.map(p=>p.nick)).size,24);
});

test('rinomina stabile, nickname univoco e compatibilità con il pannello precedente',async()=>{
  const a=crea(), st=a.U.ctx.storage, admin=await a.giocatore('Curatore',{admin:true}), u=await a.giocatore('Giulia');
  const salva=corpo=>api(a,admin,'rivali-calibra',corpo);
  const {id,...p}=(await api(a,admin,'rivali-calibra')).j.rivali[0];
  const base={...p,id,revisione:0};
  await st.put('de:bot:'+id,1070);
  assert.equal((await salva({...base,nick:'giulia'})).status,409);
  assert.equal((await salva({...base,nick:'milo-blu'})).status,409);
  assert.equal((await salva({...base,nome:' '})).status,400);
  assert.equal((await salva({...base,nick:' astro_LUCE ',nome:'Astra'})).status,200);
  const lista=(await api(a,u,'classifica',{tipo:'duelli'})).j.classifica;
  assert.deepEqual([lista[0].nick,lista[0].valore],['astro_luce',1070]);
  nascosto(lista);
  assert.equal((await api(a,u,'profilo',{nick:'astro_luce',nome:'Giulia'})).status,409);
  const {ritmo,pazienza,precisione,curiosita}=p;
  const vecchio=await salva({id,ritmo,pazienza,precisione,curiosita,revisione:1});
  assert.equal(vecchio.j.rivali.find(x=>x.id===id).nick,'astro_luce');
  assert.equal((await salva({...base,revisione:2,nick:'astro-verde'})).status,200);
  assert.equal((await api(a,u,'profilo',{nick:'astro_luce',nome:'Giulia'})).status,200);
});

test('la cadenza migra dal vecchio slot e ruota tutti i 24 rivali nel circuito',async()=>{
  const a=crea(), st=a.U.ctx.storage;
  assets(a);
  const inizio=7200000*1000;
  await st.put('rivali:circuito',{slot:1000,stat:{},recenti:[]});
  await a.U.incontroRivali(inizio);
  assert.equal((await st.get('rivali:circuito')).recenti.length,0);
  for (let n=1;n<=24;n++) await a.U.incontroRivali(inizio+n*900000);
  const c=await st.get('rivali:circuito');
  assert.equal(Object.keys(c.stat).length,24);
  assert.equal(Object.values(c.stat).reduce((somma,p)=>somma+p.partite,0),48);
});

test('il circuito registra mosse effettive e punti una volta per fascia, senza esporre le soluzioni',async()=>{
  const a=crea(), u=await a.giocatore('Fenice',{admin:true});
  assets(a);
  const ora=Date.now();
  await Promise.all([a.U.incontroRivali(ora),a.U.incontroRivali(ora)]);
  const d=(await api(a,u,'rivali-circuito')).j;
  assert.equal(d.recenti.length,1);
  const [m]=d.recenti;
  assert.equal(m.parola,undefined);
  assert.equal(m.mosseA,undefined);
  assert.ok(m.tentativiA+m.tentativiB>0);
  assert.equal(d.rivali.reduce((s,p)=>s+p.partite,0),2);
  assert.equal(d.rivali.reduce((s,p)=>s+p.punti,0),m.vincitore?3:2);
  assert.equal((await a.U.ctx.storage.list({prefix:'de:'})).size,m.vincitore?2:0);
});

test('durante una sfida il rivale gioca le mosse scadute e una resa non sblocca progressione',async()=>{
  const a=crea(), st=a.U.ctx.storage, u=await a.giocatore('Lunare');
  assets(a);
  await st.put('percorso:'+u.id,{solo:percorsi.solo,vittorie:0});
  const {codice}=(await api(a,u,'duello-classica-cerca',{})).j.duello;
  await attendi(st,codice);
  await api(a,u,'duello-stato',{codice});
  const d=await st.get('dl:'+codice);
  d.via-=1000*d.passiRivale[0].secondi+100;
  await st.put('dl:'+codice,d);
  const vista=(await api(a,u,'duello-stato',{codice})).j.duello;
  assert.equal(vista.avversario.tent,1);
  assert.equal(vista.avversario.ultima,undefined);
  nascosto(vista);
  assert.equal((await st.get('dl:'+codice)).b.ultima,d.passiRivale[0].parola);
  const m=(await api(a,u,'duello-mossa',{codice,arreso:true})).j.duello;
  assert.equal(m.vincitore,vista.avversario.nick);
  assert.equal((await api(a,u,'percorso')).j.vittorie,0);
});

test('Classificata mista: risposta verificata, Elo e premio unici, stesso elenco e profilo',async()=>{
  const a=crea(), st=a.U.ctx.storage, u=await a.giocatore('stella');
  await st.put('cfg:eco',{scritture:true});
  const cerca=async()=> (await api(a,u,'duello-cerca',{})).j.duello;
  const {codice}=await cerca();
  await attendi(st,codice);
  const d=(await api(a,u,'duello-stato',{codice})).j.duello;
  assert.equal((await cerca()).codice,codice);
  assert.ok(percorsi.classificata.includes(d.enigma));
  assert.equal((await api(a,u,'duello-mossa',{codice,parola:'falso',risolta:true})).j.duello.vincitore,'');
  const m={codice,risolta:true,parola:enigmi.get(d.enigma).parola,tentativi:2};
  for (const r of await Promise.all([api(a,u,'duello-mossa',m),api(a,u,'duello-mossa',m)]))
    assert.equal(r.j.duello.vincitore,u.nick);
  const righe=(await api(a,u,'classifica',{tipo:'duelli'})).j.classifica;
  assert.equal(righe.length,2);
  assert.equal(righe[0].nick,u.nick);
  assert.ok((await nickRivali(st)).has(righe[1].nick));
  nascosto(righe);
  assert.equal(righe[1].nick,d.avversario.nick);
  const esito=(await api(a,u,'duello-stato',{codice})).j.duello;
  assert.equal(esito.io.ratingDopo,righe[0].valore);
  assert.ok(esito.io.ratingPrima < esito.io.ratingDopo);
  assert.ok(righe[0].valore>righe[1].valore);
  assert.equal((await st.get('eco:'+u.id)).duelliClass,1);
  assert.equal((await st.get('eco:'+u.id)).monete,25);
  assert.equal(await st.get('rivale-attivo:'+u.id),undefined);
  const altra=await cerca();
  await attendi(st,altra.codice);
  const nuova=(await api(a,u,'duello-stato',{codice:altra.codice})).j.duello;
  const reso=(await api(a,u,'duello-mossa',{codice:altra.codice,arreso:true})).j.duello;
  assert.equal(reso.vincitore,nuova.avversario.nick);
  assert.equal((await st.get('eco:bot:'+await rivaleDi(st,altra.codice))).monete,25);
  const mia=(await api(a,u,'classifica',{tipo:'duelli',ambito:'amici'})).j.classifica;
  assert.deepEqual(mia.map(x=>x.nick),[u.nick]);
});

async function torneoMisto(formato, opzioni={}) {
  const a=crea(), st=a.U.ctx.storage, u=await a.giocatore('luna',{monete:1000,admin:true});
  const ora=a.orologio.ora, id='prova1';
  await st.put('cfg:eco',{scritture:true});
  const profili=(await api(a,u,'rivali-calibra')).j.rivali;
  for (const p of profili) await api(a,u,'rivali-calibra',{...p,ritmo:8,pazienza:1,precisione:100,curiosita:0,revisione:0});
  const t={id,formato,capienza:8,costo:0,quota:20,escrow:0,creatore:u.id,creatoreNick:u.nick,
    visibilita:'pubblico',creato:new Date(ora).toISOString(),iscrizioniFino:new Date(ora+10000).toISOString(),
    stato:'iscrizioni',iscritti:[],rivaliAmmessi:true,premiPrevisti:[72,40,32],montepremiMassimo:144,eventi:[],
    enigmi:[],enigmiRiserva:Array.from({length:35},(_,i)=>({id:'privato'+i, parola:'termometro',
      indizi:Array(5).fill('Strumento per misurare la temperatura.')})),...opzioni};
  await st.put('tr:'+id,t);
  await st.put('trAttivi',[id]);
  if (t.qualificazione || t.mondiale || t.finaleCircuito) {
    t.iscritti=[{id:u.id,nick:u.nick,ordine:1}];
    await st.put('tr:'+id,t);
  } else {
    const pre=(await api(a,u,'torneo-preventivo-iscrizione',{id})).j;
    nascosto(pre);
    assert.equal((await api(a,u,'torneo-unisciti',{id,preventivo:pre.nonce})).status,200);
  }
  a.orologio.ora+=11000;
  const leggi=async()=> (await api(a,u,'torneo-stato',{id})).j.torneo;
  return {a,st,u,t,leggi};
}

test('Torneo misto: quote da quattro saldi, il bot primo resta in classifica ma il premio va al giocatore vero',async(c)=>{
  // Mantieni ripetibile l’ordine dei piazzamenti, a prescindere dai premi.
  const caso=Math.random; let k=0;
  Math.random=()=>(++k*0.6180339887)%1;
  c.after(()=>{ Math.random=caso; });
  const {a,st,t,u,leggi}=await torneoMisto('punteggio');
  assert.equal((await leggi()).posti,4);
  const gara=await st.get('tr:'+t.id);
  assert.equal(gara.escrow,80);
  const bot=gara.iscritti.filter(g=>g.rivale);
  assert.equal(bot.length,3);
  for (const g of bot) assert.equal((await st.get('eco:'+g.id)).monete,100);
  const saldoIniziale=(await st.get('eco:'+u.id)).monete;
  a.orologio.ora=Date.parse(gara.fine)+1;
  const fine=(await leggi()).risultato;
  nascosto(fine);
  assert.ok((await nickRivali(st)).has(fine.classifica[0].nick));
  assert.equal(fine.classifica[0].risolti,5);
  assert.equal(fine.classifica[0].premio,0);
  for (const g of bot) assert.equal(fine.classifica.find(r=>r.nick===g.nick).premio,0);
  assert.equal(fine.premiAccreditati,37);
  assert.equal(fine.classifica.reduce((n,r)=>n+r.premio,0),37);
  assert.equal((await st.get('eco:'+u.id)).monete,saldoIniziale+37);
  assert.deepEqual([fine.montepremi,fine.trattenuta],[72,8]);
  await leggi();
  // Il rivale primo in classifica non incassa: il premio del primo posto va al giocatore vero.
  for (const g of bot) assert.equal((await st.get('eco:'+g.id)).monete,100);
  const vero=gara.iscritti.find(g=>!g.rivale);
  assert.equal(fine.classifica.find(r=>r.nick===vero.nick).premio,37);
  const premi=[...(await st.list({prefix:'mv:'})).values()].filter(m=>m.tipo==='torneo-premio');
  assert.deepEqual(premi.map(m=>[m.monete,m.rif]),[[37,t.id]]);

  // Un risultato salvato prima della correzione resta leggibile senza riaccrediti.
  const vecchio=await st.get('tr:'+t.id);
  delete vecchio.risultato.premiAccreditati;
  vecchio.risultato.classifica[0].premio=37;
  await st.put('tr:'+t.id,vecchio);
  const pubblico=(await api(a,u,'torneo-risultato',{id:t.id})).j;
  assert.deepEqual(pubblico.risultato,fine);
  assert.deepEqual(pubblico.torneo.risultato,fine);
  assert.deepEqual((await leggi()).risultato,fine);
  assert.equal((await st.get('eco:'+u.id)).monete,saldoIniziale+37);
  assert.equal((await st.get('tr:'+t.id)).risultato.classifica[0].premio,37);
});

test('Il premio pubblicato rispetta il limite del saldo anche con un accredito parziale',async()=>{
  const {a,st,t,u,leggi}=await torneoMisto('punteggio');
  await leggi();
  const gara=await st.get('tr:'+t.id);
  const {MONETE_MAX}=await import('../eco/config.js');
  const k='eco:'+u.id;
  await st.put(k,{...await st.get(k),monete:MONETE_MAX-7});
  a.orologio.ora=Date.parse(gara.fine)+1;
  const fine=(await leggi()).risultato;
  assert.equal(fine.montepremi,72);
  assert.equal(fine.premiAccreditati,7);
  assert.equal(fine.classifica.find(r=>r.nick===u.nick).premio,7);
  assert.equal((await st.get(k)).monete,MONETE_MAX);
  assert.deepEqual((await leggi()).risultato,fine);
  const premi=[...(await st.list({prefix:'mv:'})).values()].filter(m=>m.tipo==='torneo-premio');
  assert.deepEqual(premi.map(m=>m.monete),[7]);
});

test('Il rivale vince il ticket di qualificazione, conserva il vantaggio e paga le stesse condizioni',async()=>{
  const {a,st,t,leggi}=await torneoMisto('punteggio',{qualificazione:'2026-11-30',quota:0});
  await leggi();
  const gara=await st.get('tr:'+t.id);
  a.orologio.ora=Date.parse(gara.fine)+1;
  const result=(await leggi()).risultato;
  const primo=gara.iscritti.find(g=>g.nick===result.classifica[0].nick);
  assert.equal(primo.rivale!==undefined,true);
  nascosto(result);
  assert.equal((await st.get('eco:'+primo.id)).monete,20);
  assert.deepEqual(await st.get('ticket-weekend:'+primo.id),[t.id]);
  assert.equal(await st.get('qualifica-gratis:'+primo.id),true);
  assert.equal(await st.get('qualifica:2026-11-30:'+primo.id),t.id);
});

test('Serie a eliminazione con bot: disputano le manche e compare il vincitore nel tabellone',async()=>{
  const {a,st,t,leggi}=await torneoMisto('eliminazione',{serieAttive:true});
  await leggi();
  for (let i=0;i<20;i++) {
    a.orologio.ora+=180000;
    const d=await leggi();
    if (d.stato==='concluso') {
      assert.ok((await nickRivali(st)).has(d.risultato.classifica[0].nick));
      nascosto(d);
      assert.equal(d.tabellone.turno,2);
      const premi=[...(await st.list({prefix:'mv:'})).values()].filter(m=>m.tipo==='torneo-premio');
      assert.equal(premi.length,1);
      assert.equal(d.risultato.classifica[0].premio,0);
      assert.equal(d.risultato.premiAccreditati,premi[0].monete);
      assert.equal(d.risultato.classifica.reduce((n,r)=>n+r.premio,0),premi[0].monete);
      const gara=await st.get('tr:'+t.id);
      const finale=gara.tabellone.sfide.at(-1)[0];
      assert.ok(finale.serie.giocate>=3);
      assert.ok(finale.serie.storia.some(m=>m.tentativi.some(n=>n>0)));
      const cielo=await st.get('cielo-duello:'+t.id+':'+finale.enigma);
      assert.ok(cielo.some(m=>m.affinita===100));
      return;
    }
  }
  assert.fail('Il tabellone deve concludersi.');
});

test('Solo rivali con i propri quattro ticket entrano nella finale; gli altri non occupano posti',async()=>{
  const {st,leggi}=await torneoMisto('punteggio',{finaleCircuito:true,quota:0});
  const ticket=['w1','w2','w3','w4'];
  for (const id of ['nora','milo','teo']) await st.put('ticket-weekend:bot:'+id,ticket);
  await st.put('ticket-weekend:bot:bea',ticket.slice(1));
  assert.equal((await leggi()).posti,4);
  for (const id of ['nora','milo','teo']) assert.deepEqual(await st.get('ticket-weekend:bot:'+id),[]);
  assert.deepEqual(await st.get('ticket-weekend:bot:bea'),ticket.slice(1));
});

test('Mondiale: il pass è obbligatorio per i bot e viene impegnato una volta sola',async()=>{
  const {st,t,leggi}=await torneoMisto('eliminazione',{mondiale:true,serieAttive:true,quota:0});
  for (const id of ['nora','milo','teo','bea']) await st.put('podio-circuito:bot:'+id,{
    mondiali:['pass'], utilizzati:id==='bea'?{pass:'precedente'}:{}});
  const gara=await leggi();
  assert.equal(gara.posti,4);
  await leggi();
  for (const id of ['nora','milo','teo']) assert.deepEqual((await st.get('podio-circuito:bot:'+id)).utilizzati,{pass:t.id});
  assert.deepEqual((await st.get('podio-circuito:bot:bea')).utilizzati,{pass:'precedente'});
});

test('Party su invito: i posti privati restano disponibili solo ai partecipanti invitati',async()=>{
  const {a,st,t}=await torneoMisto('punteggio');
  const gara=await st.get('tr:'+t.id);
  gara.visibilita='party'; gara.quota=0; gara.escrow=0;
  await st.put('tr:'+t.id,gara);
  await a.U.alarm();
  const fine=await st.get('tr:'+t.id);
  assert.equal(fine.stato,'annullato');
  assert.equal(fine.iscritti.filter(g=>g.rivale).length,0);
});

test('Admin crea, archivia e riattiva un bot conservando identità, premi e duelli in corso', async()=>{
  const {a,st,u,t,leggi}=await torneoMisto('eliminazione',{serieAttive:true});
  const ospite=await a.giocatore('Sirio');
  const salva=b=>api(a,u,'rivali-calibra',b);
  const lista=async()=> (await api(a,u,'rivali-calibra')).j.rivali;
  const nuovo={azione:'crea',nome:'Iride',nick:'iride.7',ritmo:10,pazienza:2,precisione:70,curiosita:15};
  assert.equal((await api(a,ospite,'rivali-calibra',nuovo)).status,403);
  const originali=await lista();
  for (const p of originali) await salva({id:p.id,revisione:p.revisione,azione:'archivia'});
  const richieste=await Promise.all([salva(nuovo),salva(nuovo)]);
  assert.deepEqual(richieste.map(r=>r.status).sort(),[200,409]);
  const [p]=(await lista()).filter(x=>x.attivo!==false);
  const corrente=async()=> (await lista()).find(x=>x.id===p.id);
  const stato=async azione=>salva({id:p.id,azione,revisione:(await corrente()).revisione});
  const cerca=async()=> {
    const {codice}=(await api(a,ospite,'duello-classica-cerca',{})).j.duello;
    await attendi(st,codice);
    return (await api(a,ospite,'duello-stato',{codice})).j.duello;
  };
  const primo=await cerca();
  assert.equal(await rivaleDi(st,primo.codice),p.id);
  await api(a,ospite,'duello-mossa',{codice:primo.codice,arreso:true});
  const secondo=await cerca();
  assert.equal(await rivaleDi(st,secondo.codice),p.id);
  // Un nuovo partecipante e due rivali storici completano il tabellone.
  for (const altro of (await lista()).filter(x=>x.attivo===false).slice(0,2))
    await salva({id:altro.id,revisione:altro.revisione,azione:'riattiva'});
  await leggi();
  const partita=await st.get('tr:'+t.id);
  assert.ok(partita.profiliRivali['bot:'+p.id]);
  assert.equal(await stato('archivia').then(r=>r.status),200);
  assert.equal((await lista()).find(x=>x.id===p.id).attivo,false);
  assert.equal((await salva(nuovo)).status,409);
  const fine=(await api(a,ospite,'duello-mossa',{codice:secondo.codice,arreso:true})).j.duello;
  assert.equal(fine.vincitore,p.nick);
  for (let i=0;i<20;i++) {
    a.orologio.ora+=180000;
    if ((await leggi()).stato==='concluso') break;
  }
  assert.ok((await leggi()).risultato.classifica.some(x=>x.nick===p.nick));
  const saldo=await st.get('eco:bot:'+p.id);
  assert.ok(saldo);
  assert.equal((await stato('riattiva')).status,200);
  assert.equal((await corrente()).umani.partite,2);
  assert.deepEqual(await st.get('eco:bot:'+p.id),saldo);
});

test('nessun rivale attivo: coda aperta alle persone, circuito e weekend senza bot', async()=>{
  const a=crea(), st=a.U.ctx.storage, admin=await a.giocatore('Norma',{admin:true});
  const salva=b=>api(a,admin,'rivali-calibra',b);
  const tutti=(await api(a,admin,'rivali-calibra')).j.rivali;
  for (const p of tutti) await salva({id:p.id,revisione:0,azione:'archivia'});
  const {codice}=(await api(a,admin,'duello-cerca',{})).j.duello;
  await attendi(st,codice);
  assert.equal((await api(a,admin,'duello-stato',{codice})).j.duello.avversario,null);
  await a.U.incontroRivali(a.orologio.ora);
  assert.equal(await st.get('rivali:circuito'),undefined);
  const {weekend}=await import('../eco/rivali.js');
  const evento=await st.transaction(tx=>weekend(tx,{enigmi:[],membri:{}},a.orologio.ora,true));
  assert.deepEqual(evento.weekendRivali,{});
});

test('profilo pubblico di un rivale: nickname aggiornato, Elo e conteggi delle partite registrate',async()=>{
  const a=crea(), st=a.U.ctx.storage, u=await a.giocatore('Profilo',{admin:true});
  await st.put('rivali:circuito',{stat:{nora:{partite:5,vinte:3,pari:1}},recenti:[]});
  await st.put('rivali:contro-giocatori',{nora:{partite:3,vinte:1,pari:0}});
  await st.put('de:bot:nora',1042);
  const p=(await api(a,u,'profilo-pubblico',{nick:'@nora-di-carta'})).j;
  assert.deepEqual([p.partite,p.vittorie,p.pareggi,p.puntiCircuito,p.duello],[8,4,1,10,1042]);
  assert.equal(p.ritmo,undefined);
  assert.equal((await api(a,u,'profilo-pubblico',{rivale:'nora',nick:'nome-precedente'})).j.nick,p.nick);
  assert.equal((await api(a,u,'profilo-pubblico',{nick:'inesistente'})).status,404);
});

test('livelli pronti, bot nuovo con un tocco e anteprima di gioco senza salvare', async()=>{
  const a=crea(), u=await a.giocatore('Viola'), admin=await a.giocatore('Curatore',{admin:true});
  const salva=b=>api(a,admin,'rivali-calibra',b);
  const quadro=(await salva()).j;
  assert.deepEqual(Object.keys(quadro.livelli),['facile','medio','difficile','campione']);
  assert.ok(quadro.rivali.every(p=>quadro.livelli[p.livello] && typeof p.personalizzato==='boolean'));
  assert.equal((await api(a,u,'rivali-calibra',{azione:'suggerisci'})).status,403);
  const s=(await salva({azione:'suggerisci'})).j;
  assert.ok(s.nome && /^[a-z0-9][a-z0-9_.-]{2,15}$/.test(s.nick) && s.bio);
  const r=await salva({azione:'crea',livello:'campione'});
  assert.equal(r.status,200);
  const nuovo=r.j.rivali.find(p=>!quadro.rivali.some(x=>x.id===p.id));
  assert.ok(nuovo.nome && nuovo.nick && nuovo.bio);
  assert.equal(nuovo.livello,'campione');
  assert.equal(nuovo.personalizzato,false);
  assert.equal(nuovo.ritmo,7);
  const dopo=(await salva({id:nuovo.id,revisione:nuovo.revisione,livello:'facile'})).j.rivali.find(p=>p.id===nuovo.id);
  assert.deepEqual([dopo.livello,dopo.ritmo,dopo.pazienza,dopo.nick],['facile',24,5,nuovo.nick]);
  assert.equal((await salva({id:nuovo.id,revisione:dopo.revisione,livello:'leggendario'})).status,400);
  assert.equal((await salva({id:nuovo.id,revisione:dopo.revisione,bio:'x'.repeat(121)})).status,400);
  const f=(await salva({azione:'anteprima',livello:'facile'})).j, c=(await salva({azione:'anteprima',livello:'campione'})).j;
  assert.equal(f.partite,60);
  assert.ok(c.risolti>f.risolti);
  assert.ok(c.secondiMedi<(f.secondiMedi??Infinity));
  assert.equal((await salva({azione:'anteprima'})).status,400);
  assert.equal((await salva()).j.rivali.length,quadro.rivali.length+1);
});

test('qualificazione vinta da un rivale: ticket e ingresso gratuito anche al primo giocatore vero', async()=>{
  const {premiaQualificazione}=await import('../eco/qualificazioni.js');
  const dati=new Map([['u:umano',{id:'umano'}]]);
  const txn={get:async k=>dati.get(k), put:async (k,v)=>{dati.set(k,v);}};
  const classifica=[{id:'bot:nora',punti:300},{id:'umano',punti:120},{id:'altro',punti:80}];
  await premiaQualificazione(txn,{id:'q1'},classifica,classifica.slice(1));
  assert.deepEqual(dati.get('ticket-weekend:bot:nora'),['q1']);
  assert.deepEqual(dati.get('ticket-weekend:umano'),['q1']);
  assert.equal(dati.get('ticket-weekend:altro'),undefined);
  assert.deepEqual(classifica.map(g=>!!g.premioCircuito),[true,true,false]);
});
