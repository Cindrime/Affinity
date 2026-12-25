import test from "node:test";
import assert from "node:assert/strict";
import formati from "../party/formati.json" with { type: "json" };
import * as M from "../eco/party_motore.js";
import { Party } from "../eco/party.js";
import { finaleParty, momentoRound } from "../eco/party_momenti.js";
import { storage } from "./ambiente.mjs";

async function serata(parole, acceso=true) {
  const contesto = {
    formati:{...formati,serate:[{id:formati.predefinita,nome:"Prova",round:[{tipo:"telepatia",titolo:"Telepatia",temi:["pranzo"]}]}]},
    ora:Date.now(), rnd:()=>0.1, servizi:{vicinanza:async()=>31},
  };
  const s = M.nuovaStanza({codice:"11111",...contesto});
  s.momentiAttivi=acceso;
  s.tv="segreto";
  for (const i of parole.keys()) M.entra(s,{id:"g"+i,chiave:"k"+i,nome:"Socio "+i,ora:contesto.ora});
  const vista = () => M.vista(s,null,contesto.formati,contesto.ora);
  await M.avvia(s,contesto);
  if(s.fase==="presenta") await M.avanti(s,contesto);
  for(const [i,testo] of parole.entries()){
    if(testo) await M.azione(s,"g"+i,{testo},contesto);
    assert(!vista().finale);
  }
  for (let i=0;s.fase!=="fine" && i<4;i++) {
    assert(!vista().finale);
    await M.avanti(s,contesto);
  }
  assert.equal(s.fase,"fine");
  return {s,vista};
}

test("Telepatia solo al finale, con scadenza identica su TV e telefoni",async()=>{
  const {s,vista}=await serata(["pizza","pizza","tergicristallo"]);
  const finale=vista().finale;
  assert.deepEqual(finale.momenti,[{tipo:"solista",parola:"tergicristallo",comune:"pizza",round:1,id:"g2"}]);
  assert.deepEqual(M.vista(s,s.giocatori[0],formati,s.finita+1300).finale,finale);
  assert(!M.vista(s,null,formati,finale.inizio+finale.durata).finale);
  M.esci(s,"g2");
  assert(!vista().finale);
  assert(!(await serata(["pizza","pizza",null])).vista().finale);
  assert(!(await serata(["pizza","pizza","messaggio privato"])).vista().finale);
  assert(!(await serata(["pizza","pizza","pizza"],false)).vista().finale);
  assert.equal((await serata(["pizza","pizza"])).vista().finale.momenti[0].tipo,"coro");
});

test("Il salto condiviso è riservato a TV e capo, la rivincita riparte pulita",async()=>{
  for (const chi of [{ruolo:"tv",chiave:"segreto"},{ruolo:"tel",id:"g0",chiave:"k0"}]) {
    const {s}=await serata(["pizza","pizza"]);
    const stanza=new Party({storage:storage(),getWebSockets:()=>[]},{});
    stanza.s=s;
    stanza.adesso=()=>s.finita+200;
    const esegui=(chi,t)=>stanza.gestisci({...chi,azione:{t}},null);
    assert((await esegui({ruolo:"tel",id:"g1",chiave:"k1"},"podio")).errore);
    assert(stanza.vistaPer(null).finale);
    assert((await esegui(chi,"podio")).ok);
    assert(!stanza.vistaPer(null).finale);
    assert((await esegui(chi,"rivincita")).ok);
    assert(!s.saltaMomenti);
    assert.deepEqual(s.storia,[]);
  }
});

test("Nessuna parola di un tentativo, nessuna associazione o scheda privata nei momenti",()=>{
  const g=[{id:"a"},{id:"b"}], prima=new Map([["a",2],["b",1]]), dopo=new Map([["a",1],["b",2]]);
  const momento=(tipo,dati,fine=prima)=>momentoRound({tipo,dati},g,prima,fine);
  const quasi=momento("indovina",{migliori:{a:{pct:99.99,parola:"non pubblicare"}},trovate:[]});
  assert.deepEqual(quasi,{tipo:"soffio",id:"a",pct:99.99});
  const imp=momento("impostore",{preso:false,impostore:"b",conta:{a:1},associazioni:{b:"non pubblicare"},voti:{b:"a"}});
  assert.deepEqual(imp,{tipo:"impostore",id:"b"});
  assert(!momento("impostore",{preso:false,impostore:"b",conta:{}}));
  const salita=momento("scrivi_vota",{voti:{b:"a"}},dopo);
  assert.deepEqual(salita,{tipo:"rimonta",id:"a",posto:2});
  const storia=[quasi,quasi,imp,salita,{tipo:"lampo",id:"a"}].map(momento=>({momento}));
  const finale=finaleParty({fase:"fine",finita:1,storia,momentiAttivi:true},g,20);
  assert.deepEqual(finale.momenti.map(m=>m.round),[1,3,4]);
});
