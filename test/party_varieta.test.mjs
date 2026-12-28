import test from "node:test";
import assert from "node:assert/strict";
import formati from "../party/formati.json" with {type:"json"};
import * as M from "../eco/party_motore.js";
import {estraiTesto, ruoloSegreto} from "../eco/party_varieta.js";

function serie(attiva) {
  let seed=4027;
  const rnd=()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296);
  return async nome=>{
    let ripetute=0, doppio=0;
    for(let i=0;i<1000;i++){
      const s=M.nuovaStanza({codice:"12345",formati,ora:1});
      s.serata=formati.serate.find(x=>x.nome===nome).id;
      s.ritmoAttivo=true;
      s.varietaAttiva=attiva;
      for(let j=0;j<4;j++) M.entra(s,{id:"g"+j,nome:"Demo"+j,ora:1});
      const precedenti={};
      let ripete=false;
      for(let partita=0;partita<2;partita++){
        if(partita) M.rivincita(s);
        let v=partita*10, ultimo;
        const ctx={formati,ora:2,rnd,servizi:{
          enigma:async()=>({id:"a"+v++,parola:"luna",indizi:["notte","cielo","fasi"]}),
          vicinanza:async()=>50,
        }};
        await M.avvia(s,ctx);
        for(let j=0;j<60 && s.fase!=="fine";j++){
          if(s.fase==="gioco"){
            for(const campo of ["tema","spunto"]){
              const x=s.round.dati[campo];
              if(x!=null){
                const k=campo+s.indice;
                if(precedenti[k]===x) ripete=true;
                precedenti[k]=x;
              }
            }
            if(s.round.tipo==="impostore"){
              if(ultimo===s.round.dati.impostore) doppio++;
              ultimo=s.round.dati.impostore;
            }
          }
          ctx.ora=s.scadenza;
          await M.scaduto(s,ctx);
        }
        assert.equal(s.fase,"fine");
      }
      if(ripete) ripetute++;
    }
    return {ripetute,doppio};
  };
}

test("Tre serate, mille coppie per formato e per configurazione, quattro telefoni",async t=>{
  const prima=serie(false), dopo=serie(true);
  for(const nome of ["Nessuno è innocente","Famiglia cosmica","Amici per caso"]){
    const a=await prima(nome), b=await dopo(nome);
    t.diagnostic(JSON.stringify({nome,prima:a,dopo:b}));
    assert.ok(a.ripetute>0);
    assert.equal(b.ripetute,0);
    if(a.doppio) assert.ok(b.doppio>0 && b.doppio<a.doppio/2);
  }
});

test("Rotazione limitata, sopravvive al salvataggio, nessuna fuga nelle viste",async()=>{
  const s=M.nuovaStanza({codice:"12345",ora:1,formati});
  s.varietaAttiva=true;
  const rnd=()=>0;
  for(let i=0;i<110;i++) estraiTesto(s,["testo"+i],rnd);
  assert.equal(s.testiRecenti.length,96);
  const lista=["A","B","C"];
  assert.equal(new Set(lista.map(()=>estraiTesto(s,lista,rnd))).size,3);
  assert.notEqual(estraiTesto(JSON.parse(JSON.stringify(s)),lista,rnd),"C");
  for(let i=0;i<4;i++) M.entra(s,{id:"g"+i,nome:"Demo"+i,ora:1});
  s.giocatori[0].online=false;
  for(let j=0;j<50;j++) assert.notEqual(ruoloSegreto(s,s.giocatori,"traditore",rnd).id,"g0");
  assert.equal(s.ruoliRecenti.traditore.length,6);
  await M.avvia(s,{formati,ora:1,rnd,servizi:{}});
  for(const g of [null,...s.giocatori]){
    assert.doesNotMatch(JSON.stringify(M.vista(s,g,formati,1)),/testiRecenti|ultimaMissione|ruoliRecenti|testo109/);
  }
});

test("Sotto tre telefoni attivi non si assegna un ruolo deducibile, anche dopo la presentazione",async()=>{
  for(const disconnessione of ["prima","durante"]){
    const f=structuredClone(formati);
    const s=M.nuovaStanza({codice:"12345",ora:1,formati:f});
    s.varietaAttiva=true;
    const def=M.definizioneSerata(s,f);
    def.round=[{tipo:"impostore",titolo:"Segreto"}, {tipo:"telepatia",titolo:"Insieme"}, {tipo:"traditore",titolo:"Finale"}];
    for(let i=0;i<4;i++) M.entra(s,{id:"g"+i,nome:"Demo"+i,ora:1});
    const escono=()=>s.giocatori.slice(2).forEach(g=>g.online=false);
    const ctx={formati:f,ora:1,rnd:()=>0,servizi:{}};
    if(disconnessione==="prima") escono();
    await M.avvia(s,ctx);
    if(disconnessione==="durante"){
      assert.equal(s.round.tipo,"impostore");
      escono();
      await M.avanti(s,ctx);
    }else assert.equal(s.traditore,null);
    assert.equal(s.round.tipo,"telepatia");
    assert.equal(M.vista(s,null,f,1).totale,1);
  }
});
