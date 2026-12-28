import test from "node:test";
import assert from "node:assert/strict";
import {storage} from "./ambiente.mjs";
import {torneoStato} from "../eco/utenti.js";
import * as C from "../eco/config.js";

const ora = Date.UTC(2026, 9, 8, 13);
const chiuso = (punti = 110, secondi = 10) =>
  ({finito: true, risolto: true, punti, secondi, indizi: 1, tentativi: 1});
function gara() {
  const iscritti = ["a","b","c","d"].map((id, ordine) => ({id, nick: "nick"+id, ordine}));
  return {id: "t1", formato: "punteggio", visibilita: "pubblico", stato: "in_corso",
    fine: new Date(ora + 600000).toISOString(), iscritti, creatore: "a", capienza: 8,
    escrow: 80, premiPrevisti: [], eventi: [],
    enigmi: [1,2,3].map(i => ({parola:"chiave"+i, indizi:["uno","due"]})),
    giocatori:{a:{enigmi:[chiuso()]}, b:{enigmi:[chiuso()]}, c:{enigmi:[chiuso(95)]}, d:{enigmi:[]}}};
}
async function leggi(t, uid = "a") {
  const st = storage();
  await st.put("tr:t1", t);
  const r = await torneoStato({st,uid,ora,nick:"nick"+uid,rac:async()=>({})},{id:t.id});
  assert.equal(r.status,200);
  return (await r.json()).torneo;
}

test("Torneo · ex aequo, premio diviso e limite con indizi e tempo, senza divulgare gli altri", async () => {
  const t = gara();
  const premi = C.premiEffettivi(t.formato,8,4,C.montepremiDa(80));
  const quota = Math.ceil((premi[0] + (premi[1] || 0))/2);
  assert.ok(quota > 0);
  assert.deepEqual((await leggi(t)).mio.proiezione, {posizione:1, pari:true, massimo:330, monete:quota});
  assert.equal((await leggi(t,"visitatore")).mio, undefined);
  const terzo = await leggi(t,"c");
  assert.equal(terzo.mio.proiezione.posizione,3);
  assert.equal(terzo.mio.proiezione.distacco,15);
  assert.equal(terzo.mio.proiezione.criterio,"punti");
  t.giocatori.a.enigmi.push({inizio:ora-60000,indizi:2,tentativi:0,finito:false});
  const vista = await leggi(t);
  assert.equal(vista.mio.proiezione.massimo,305);
  assert.equal(vista.mio.proiezione.criterio,"tempo");
  assert.equal(vista.mio.proiezione.distacco,60);
  assert.doesNotMatch(JSON.stringify(vista), /chiave[23]/);
  assert.equal(vista.risultato,undefined);
  t.fine = new Date(ora+1000).toISOString();
  assert.equal((await leggi(t)).mio.proiezione.massimo,undefined);
});

test("Torneo · soluzioni, spareggio del circuito e uscita", async () => {
  const t = gara();
  t.visibilita="party";
  t.giocatori.b.enigmi=[chiuso(55),chiuso(55)];
  const p = (await leggi(t)).mio.proiezione;
  assert.deepEqual(p,{posizione:2, pari:false, criterio:"risolti", distacco:1, massimo:330});
  t.giocatori.b.enigmi=[chiuso()];
  t.finaleCircuito=true;
  const primo = (await leggi(t)).mio.proiezione;
  assert.equal(primo.ticket,"mondiale");
  assert.equal(primo.giorni,30);
  assert.equal(primo.criterio,"ordine");
  t.giocatori.b.uscito = true;
  const secondo = (await leggi(t,"b")).mio.proiezione;
  assert.deepEqual(secondo,{posizione:2, pari:false, criterio:"ordine", giorni:7});
});

test("Torneo · la stima lascia il posto all’accredito e allo spareggio effettivo", async () => {
  const t = gara();
  t.giocatori.b.enigmi = [chiuso(110, 9)];
  const p = (await leggi(t)).mio.proiezione;
  assert.equal(p.posizione, 2);
  assert.equal(p.distacco, 1);
  t.stato = "concluso";
  t.risultato = {montepremi:72, premiAccreditati:42, classifica:[
    {nick:"nickb", posizione:1, punti:110, risolti:1, tempo:9, premio:40},
    {nick:"nicka", posizione:2, punti:110, risolti:1, tempo:10, premio:2},
  ]};
  const finito = await leggi(t);
  assert.equal(finito.mio.proiezione, undefined);
  assert.deepEqual(finito.mio.confronto,{posizione:2, pari:false, criterio:"tempo", distacco:1});
  assert.equal(finito.risultato.classifica[1].premio, 2);
});

test("Torneo · qualifica con almeno un punto e calcolo al netto dei rivali", async () => {
  const t = gara();
  t.profiliRivali = {a:{}};
  t.giocatori.a.enigmi=[chiuso(110,8)];
  const p = (await leggi(t,"b")).mio.proiezione;
  assert.equal(p.posizione,2);
  assert.equal(p.monete, C.premiEffettivi(t.formato,8,4,C.montepremiDa(80))[0]);
  t.qualificazione = true;
  t.escrow = 0;
  assert.equal((await leggi(t,"b")).mio.proiezione.ticket, "weekend");
  t.giocatori.b.enigmi=[];
  t.giocatori.c.enigmi=[];
  assert.equal((await leggi(t,"b")).mio.proiezione.ticket, undefined);
});

test("Qualificazione · a pari merito un solo ticket, decide l’iscrizione", async () => {
  const t = gara();
  t.qualificazione = true;
  t.escrow = 0;
  for (const id of ["a","b"]) {
    const p = (await leggi(t,id)).mio.proiezione;
    assert.equal(p.posizione,1);
    assert.equal(p.pari,true);
    assert.equal(p.criterio,"ordine");
    assert.equal(p.ticket,id === "a" ? "weekend" : undefined);
  }
  assert.notEqual((await leggi(t,"c")).mio.proiezione.criterio,"ordine");
  t.stato = "concluso";
  t.risultato = {montepremi:0,premiAccreditati:0,classifica:["a","b"].map(id =>
    ({nick:"nick"+id,posizione:1,punti:110,risolti:1,tempo:10,premio:0}))};
  assert.equal((await leggi(t,"b")).mio.confronto.criterio,"ordine");
  t.profiliRivali = {a:{}};
  assert.equal((await leggi(t,"b")).mio.confronto.criterio,undefined);
});
