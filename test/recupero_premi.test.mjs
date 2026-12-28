import test from "node:test";
import assert from "node:assert/strict";
import {crea, storage} from "./ambiente.mjs";
import {enigmi} from "../eco/percorsi.js";
import {partitaEsito} from "../eco/utenti.js";
import {MONETE_MAX} from "../eco/config.js";

const ids = [...enigmi.keys()];
const sabato = Date.parse("2027-03-27T22:59:59Z");
const domenica = sabato + 1000; // mezzanotte di Roma, giorno del passaggio all'ora legale
const lunedi = domenica + 23 * 3600000;
const dati = (enigma, partita, extra = {}) => ({
  partita, enigma, tentativi:1, indizi:1, secondi:30, risolta:true,
  monete:999, recuperate:999, accantonate:999, daRecuperare:999, ...extra,
});
const interruttore = valore => ({ASPETTO:{idFromName:()=>1,get:()=>({
  fetch:async()=>Response.json({regole:{"funzioni.recupero_premi":{valore}}}),
})}});
async function banco() {
  const st = storage(), cx = {st, ora:sabato, uid:"prova"};
  await st.put("cfg:eco",{scritture:true});
  let n = 0;
  async function partita(i, extra) {
    const esito = await partitaEsito(cx,dati(ids[i],"sessione-"+(++n),extra));
    assert.equal(esito.status,200);
    return esito.json();
  }
  return {st,cx,partita};
}

test("Tetto parziale, gare concorrenti e riscatto nello stesso conto senza secondo premio",async()=>{
  const {st,cx,partita} = await banco();
  for(let i=0;i<18;i++) assert.equal((await partita(i)).monete,32);
  const simultanee = await Promise.all([
    partita(18,{partita:"stessa"}),partita(18,{partita:"stessa"}),partita(18),
  ]);
  assert.equal(simultanee.filter(x=>x.duplicato).length,1);
  assert.deepEqual(simultanee.filter(x=>!x.duplicato).map(x=>[x.monete,x.accantonate,x.xp]),
    [[24,8,100],[0,0,0]]);
  assert.equal((await partita(19)).daRecuperare,40);
  assert.equal((await partita(20)).daRecuperare,72);
  assert.equal((await partita(5)).monete,0);

  cx.ora = domenica;
  assert.equal((await partita(0,{risolta:false})).monete,0);
  assert.equal((await partita(0,{secondi:2})).monete,0);
  assert.equal((await partita(21)).daRecuperare,72);
  const ritenta = await Promise.all([partita(0,{partita:"ripetuta"}),partita(0,{partita:"ripetuta"}),partita(0)]);
  assert.equal(ritenta.filter(x=>x.duplicato).length,1);
  assert.deepEqual(ritenta.filter(x=>!x.duplicato).map(x=>[x.monete,x.recuperate,x.xp]),[[32,32,0],[0,0,0]]);
  const gare = await Promise.all([partita(1),partita(2)]);
  assert.deepEqual(gare.map(x=>x.recuperate),[28,0]);
  assert.equal(gare[1].daRecuperare,12);
  assert.equal((await st.get("tpg:2027-03-28:prova")).monete,92);
  cx.ora = lunedi;
  const ultima = await partita(1);
  assert.equal(ultima.monete,12);
  assert.equal(ultima.daRecuperare,0);
  assert.equal(ultima.saldo.monete,22*32);
  assert.equal(ultima.saldo.xp,22*100);
  assert.equal((await st.get("eco:prova")).premiDifferiti,undefined);
  assert.equal((await partita(1)).monete,0);
});

test("Sessantesima partita, moltiplicatori, saldo massimo, interruttore e due profili",async()=>{
  const {st,cx,partita} = await banco();
  await st.put("bonus-orario:v1",{version:1,inizio:"2027-03-27T00:00:00Z",fine:"2027-04-01T00:00:00Z",attivo:true,moltiplicatore:3});
  await st.put("tpg:2027-03-27:prova",{partite:59,monete:600});
  assert.equal((await partita(0)).accantonate,96);
  assert.equal((await partita(1)).daRecuperare,96);
  cx.ora=domenica;
  cx.uid="altro";
  assert.equal((await partita(0)).monete,96);
  assert.equal((await partita(0)).monete,0);
  cx.uid="prova";
  cx.env=interruttore(false);
  assert.equal((await partita(0)).monete,0);
  assert.equal((await st.get("eco:prova")).premiDifferiti.monete,96);
  cx.env=interruttore(true);
  assert.equal((await partita(0)).monete,32);
  cx.env=interruttore(false);
  await partita(9);
  cx.env=interruttore(true);
  assert.equal((await partita(1)).monete,28);
  assert.equal((await partita(9)).monete,0);
  cx.ora=lunedi;
  const conto = await st.get("eco:prova");
  await st.put("eco:prova",{...conto,monete:MONETE_MAX-3});
  const ultima = await partita(0);
  assert.equal(ultima.recuperate,3);
  assert.equal(ultima.daRecuperare,33);
  assert.equal((await partita(1)).daRecuperare,33);
});

test("Catalogo dinamico, identificativi inventati, risposta persa e azzeramento del conto", async()=>{
  const app = crea(), st = app.U.ctx.storage;
  app.orologio.ora = sabato;
  const g = await app.giocatore("prova");
  await st.put("cfg:eco",{scritture:true});
  await st.put("tpg:2027-03-27:"+g.id,{partite:30,monete:600});
  const [approvato] = await app.enigmi(1);
  const [sospeso] = await app.enigmi(1,{stato:"da_rivedere"});
  const invia = (id,partita) => app.chiama("/api/acc/partita-esito",{token:g.token,corpo:dati(id,partita)});
  for(const id of [sospeso,"aehtra-01","aehtra-100","inventato","!"+ids[7]]){
    const r = await invia(id,"prova-"+id);
    assert.equal(r.status,200);
    assert.equal(r.j.accantonate,undefined);
  }
  const guasto = {...app.U.ecoCx({id:g.id,u:{nick:g.nick}}),rac:async()=>{throw Error("rete")}};
  const r = await partitaEsito(guasto,dati(approvato,"prova-1"));
  assert.equal(r.status,503);
  assert.equal(await st.get("lk:partita:"+g.id+":prova-1"),undefined);
  assert.equal((await invia(approvato,"prova-1")).j.accantonate,32);
  app.orologio.ora=domenica;
  assert.equal((await invia(sospeso,"prova-2")).j.monete,0);
  assert.equal((await invia(approvato,"prova-3")).j.recuperate,32);
  assert.equal((await invia(approvato,"prova-4")).j.monete,0);
  await st.put("tpg:2027-03-28:"+g.id,{partite:30,monete:600});
  assert.equal((await invia(ids[8],"prova-5")).j.daRecuperare,32);
  await app.U.cancellaAccount(g.id,await st.get("u:"+g.id));
  assert.equal(await st.get("eco:"+g.id),undefined);
  assert.equal(await st.get("tpg:2027-03-28:"+g.id),undefined);
});

test("Spento al momento dell'esito non accantona in seguito",async()=>{
  const {st,cx,partita} = await banco();
  await st.put("tpg:2027-03-27:prova",{partite:40,monete:600});
  cx.env = interruttore(false);
  const prima = await partita(0);
  assert.equal(prima.monete,0);
  assert.equal(prima.accantonate,undefined);
  cx.ora=domenica;
  cx.env=interruttore(true);
  assert.equal((await partita(0)).monete,0);
});

test("Recuperare non riduce il valore di una nuova soluzione successiva. Un'interruzione annulla tutto",async()=>{
  const {st,cx,partita} = await banco();
  await st.put("tpg:2027-03-27:prova",{partite:35,monete:600});
  assert.equal((await partita(0)).accantonate,32);
  cx.ora = domenica;
  await st.put("tpg:2027-03-28:prova",{partite:30,monete:569});
  assert.equal((await partita(0)).recuperate,31);
  const r = await partita(1);
  assert.equal(r.monete,0);
  assert.equal(r.accantonate,32);
  assert.equal(r.daRecuperare,33);
  cx.ora = lunedi;
  const richiesta = dati(ids[0],"tentativo-da-ripetere");
  const inaffidabile = {...st,transaction: f=>st.transaction(async tx=>{
    await f(tx);
    throw Error("interruzione simulata");
  })};
  await assert.rejects(partitaEsito({...cx,st:inaffidabile},richiesta), /interruzione simulata/);
  assert.equal((await st.get("eco:prova")).premiDifferiti.monete,33);
  assert.equal(await st.get("lk:partita:prova:"+richiesta.partita),undefined);
  const ripresa = await (await partitaEsito(cx,richiesta)).json();
  assert.equal(ripresa.recuperate,32);
  assert.equal(ripresa.daRecuperare,1);
  assert.equal((await partita(1)).recuperate,1);
  assert.equal((await st.get("eco:prova")).monete,64);
});
