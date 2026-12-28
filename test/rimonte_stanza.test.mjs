import test from "node:test";
import assert from "node:assert/strict";
import {crea} from "./ambiente.mjs";

function arbitro() {
  const {U}=crea(), premi=[];
  U.premioStanza=async(g,n)=>premi.push([g.id,n]);
  U.attivita=async()=>{};
  return {U,premi};
}

function stanza(modo, n=4) {
  return { modo, codice:"12345", round:0, mosse:{}, inizio:0, esiti:[],
    enigmi:Array.from({length:modo==="2v2"?3:5},(_,i)=>"enigma"+i),
    giocatori:Array.from({length:n},(_,i)=>({id:"g"+i,nick:"demo"+i,squadra:i%2?"B":"A",punti:0})) };
}

async function turno(U,s,valori) {
  s.inizio=Date.now()-120001;
  s.mosse[s.round]=Object.fromEntries(s.giocatori.map((g,i)=>[g.id,typeof valori[i]==="object"?valori[i]:{best:valori[i]||0,arreso:true}]));
  await U.avanzaStanza(s);
}

test("Battaglia: lo spareggio decide anche argento e bronzo e sopravvive alle uscite dopo il podio",async()=>{
  const {U,premi}=arbitro(),s=stanza("battaglia");
  for(let i=0;i<4;i++)await turno(U,s,[98,55,55,55]);
  await turno(U,s,[90,25.2,25.4,25.3]);
  // I tre inseguitori scambiano posto nell'ultimo turno. Verifica
  // anche il caso con lo stesso punteggio ma somme differenti.
  assert.deepEqual(premi,[["g0",60],["g2",40],["g3",20]]);
  const t=stanza("battaglia");
  for(let i=0;i<2;i++)await turno(U,t,[90,40,40,0]);
  await turno(U,t,[90,51,50,0]);
  await turno(U,t,[90,50,51.01,0]);
  await turno(U,t,[90,50,50,0]);
  assert.deepEqual(premi.slice(3),[["g0",60],["g2",40],["g1",20]]);
  t.giocatori[2].uscito=true;
  const vista=U.vistaStanza(t,"g0");
  assert.deepEqual(vista.giocatori.map(g=>g.posto),[1,3,2,4]);
  assert.equal(vista.posti,undefined);
});

test("Parità effettiva, ritiro volontario e sala senza mosse",async()=>{
  for(const modo of ["battaglia","2v2"]){
    const {U,premi}=arbitro(),s=stanza(modo);
    for(let i=0;i<s.enigmi.length-1;i++)await turno(U,s,[92,20,78,40]);
    s.giocatori[0].uscito=true;
    await turno(U,s,[0,20,75,30]);
    assert.ok(!premi.some(([id])=>id==="g0"));
    assert.equal(s.vince,modo==="2v2"?"A":"demo2");
  }
  for(const best of [80,0]){
    const {U,premi}=arbitro(),s=stanza("battaglia");
    for(let i=0;i<5;i++) await turno(U,s,[best,best,best/2,0]);
    assert.equal(s.vince,"-");
    assert.deepEqual(premi,best?[["g0",60],["g1",60],["g2",20]]:[]);
    assert.deepEqual(s.vincitori,best?["g0","g1"]:[]);
  }
});

test("Rimonte: il server arbitra 4000 partite, abilità uguale o diversa",async t=>{
  let seed=807;
  const rnd=()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296);
  for(const modo of ["2v2","battaglia"])for(const profilo of ["pari","misto"]){
    const {U}=arbitro();
    let cambi=0, bloccate=0, pari=0, rimonte=0, spareggi=0;
    for(let i=0;i<1000;i++){
      const s=stanza(modo);
      const due=modo==="2v2";
      const capi=()=>s.giocatori.filter(g=>g.punti===Math.max(...s.giocatori.map(x=>x.punti))).map(g=>due?g.squadra:g.nick);
      let primi, primaFinale;
      for(let j=0;j<s.enigmi.length;j++){
        const mosse=s.giocatori.map((g,k)=>{
          const p=profilo==="pari"?0.55:[0.85,0.45,0.65,0.25][k];
          return rnd()<p ? {risolta:true,ms:Math.round(5000+110000*rnd())} : {arreso:true,best:Math.round(9000*rnd())/100};
        });
        await turno(U,s,mosse);
        if(!j) primi=capi();
        if(j===s.enigmi.length-2){
          primaFinale=capi();
          if(new Set(primaFinale).size>1) spareggi++;
          const [a,b]=due?s.giocatori.slice(0,2).map(g=>g.punti).sort((a,b)=>b-a):s.giocatori.map(g=>g.punti).sort((a,b)=>b-a);
          if(a-b>(due?1:10)) bloccate++;
        }
      }
      assert.equal(s.finito,true);
      if(s.vince==="-")pari++;
      else{
        if(!primi.includes(s.vince)) rimonte++;
        if(!primaFinale.includes(s.vince)) cambi++;
      }
    }
    t.diagnostic(JSON.stringify({modo,profilo,recuperoDopoPrimo:rimonte,inParitaPrimaUltimo:spareggi,sorpassiUltimo:cambi,primoIrraggiungibile:bloccate,pari}));
    // Con un punto a enigma l’ultimo del 2v2 può spezzare un pareggio,
    // ma da una posizione di svantaggio si può soltanto pareggiare.
    assert.ok(rimonte>0 && bloccate>0);
    if(modo==="2v2"){assert.equal(cambi,0);assert.ok(spareggi>0);}
    else assert.ok(cambi>0);
  }
});

test("Battaglia: primi condivisi, solo solutori idonei e tetto reale su sei finali",async()=>{
  const {U}=crea(), doni=[];
  U.regalo=async(id,p)=>doni.push([id,p.monete]);
  U.attivita=async()=>{};
  for(let giro=0;giro<6;giro++){
    const s=stanza("battaglia");
    s.giocatori[0].risolte=s.giocatori[1].risolte=1;
    const esatta={risolta:true,ms:14000};
    await turno(U,s,[esatta,esatta,63,0]);
    for(let i=1;i<5;i++)await turno(U,s,[75,75,60,0]);
    assert.deepEqual(s.vincitori,["g0","g1"]);
    assert.deepEqual(U.vistaStanza(s,"g1").giocatori.map(g=>g.posto),[1,1,3,4]);
  }
  assert.equal(doni.length,10);
  for(const id of ["g0","g1"])assert.equal(doni.filter(([x,n])=>x===id && n===60).length,5);
});
