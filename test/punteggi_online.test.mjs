import test from "node:test";
import assert from "node:assert/strict";
import {crea} from "./ambiente.mjs";
import {percorsi, enigmi} from "../eco/percorsi.js";
import * as M from "../eco/party_motore.js";

const api = (a, u, via, corpo) => a.chiama("/api/acc/" + via, {token: u.token, corpo});
async function partita(n, monete = 500) {
  const a = crea(), st = a.U.ctx.storage, utenti = [];
  await st.put("cfg:eco", {scritture: true});
  for (let i = 0; i < n; ++i) utenti.push(await a.giocatore("polare" + i, {monete, saldoServer: true, duello:1000}));
  const saldi = () => Promise.all(utenti.map(async u => {
    const {monete, rating} = await st.get("eco:" + u.id);
    return [monete, rating];
  }));
  return {a, st, utenti, saldi};
}

async function torneo(n = 1, formato = "punteggio") {
  const {a, st, utenti, saldi} = await partita(n);
  await a.riservaTornei(60);
  const c = await a.giocatore("creatore", {monete: 500});
  const p = await api(a, c, "torneo-preventivo", {formato, visibilita: "pubblico", capienza: 8});
  const crea = await api(a, c, "torneo-crea", {preventivo:p.j.nonce});
  assert.equal(crea.status, 200, JSON.stringify(crea.j));
  const id = crea.j.torneo.id;
  const azione = (i, via, dati = {}) => api(a, utenti[i], "torneo-" + via, {id, ...dati});
  const preventivo = async i => (await azione(i, "preventivo-iscrizione")).j.nonce;
  const leggi = () => st.get("tr:" + id);
  return {a, utenti, saldi, azione, preventivo, leggi};
}

test("Torneo, dopo il rimborso le conferme tardive non iscrivono di nuovo", async () => {
  const {azione, saldi, preventivo, leggi} = await torneo();
  const preventivi = [await preventivo(0), await preventivo(0)];
  const entra = preventivo => azione(0, "unisciti", {preventivo});
  for (const p of preventivi) assert.equal((await entra(p)).status, 200);
  assert.deepEqual(await saldi(), [[480, 1000]]);
  await azione(0, "esci");
  assert.deepEqual(await saldi(), [[500, 1000]]);
  const tardive = await Promise.all(preventivi.map(entra));
  assert.deepEqual(await saldi(), [[500, 1000]]);
  assert.ok(tardive.every(r => r.status === 409));
  assert.equal((await leggi()).escrow, 0);
  assert.equal((await leggi()).iscritti.length, 0);
  assert.equal((await entra(await preventivo(0))).status, 200);
  assert.deepEqual(await saldi(), [[480, 1000]]);
  assert.equal((await leggi()).escrow, 20);
});

for (const formato of ["punteggio","eliminazione"]) {
  test("Torneo " + formato + ", cronometro a zero e ultima risposta valida", async () => {
    const {a, utenti, azione, preventivo, leggi} = await torneo(8, formato);
    for (let i = 0; i < 8; ++i) {
      assert.equal((await azione(i, "unisciti", {preventivo:await preventivo(i)})).status, 200);
    }
    const t = await leggi();
    const sfida = t.tabellone?.sfide[0][0];
    const giocatori = sfida ? [sfida.a, sfida.b].map(id => utenti.findIndex(u => u.id === id)) : [0,1];
    const indice = sfida?.enigma ?? 0;
    for (const i of giocatori) await azione(i, "mossa", {azione:"apri", indice, mano:indice});
    const risolvi = i => azione(i, "mossa", {azione:"prova", parola:t.enigmi[indice].parola, indice, mano:indice});
    a.orologio.ora += 119999;
    assert.equal((await risolvi(giocatori[0])).j.giusta, true);
    a.orologio.ora++;
    const tardi = await risolvi(giocatori[1]);
    assert.notEqual(tardi.j.giusta, true);
    const finale = await leggi();
    if (sfida) {
      const risultato = finale.tabellone.sfide[0][0];
      if (risultato.serie) {
        const mano = risultato.serie.storia[0];
        assert.equal(mano.vincitore, sfida.a);
        assert.deepEqual(mano.tentativi, [1,0]);
      } else {
        assert.equal(risultato.vincitore, sfida.a);
        assert.equal(risultato.g[sfida.b].scaduto, true);
      }
    } else {
      assert.equal(finale.giocatori[utenti[0].id].enigmi[0].punti, 100);
      assert.equal(finale.giocatori[utenti[1].id].enigmi[0].scaduto, true);
    }
  });
}

async function serata() {
  const formati = {serate: [{id:"prova", round:[{tipo:"indovina", titolo:"Finale", secondi:30, moltiplicatore:2}]}]};
  const s = M.nuovaStanza({codice:"12345", ora:1, formati});
  const ctx = {ora:1, formati, rnd:() => .5, servizi:{
    enigma:async () => ({id:"e1", parola:"candela", indizi:["Luce"]}),
    valuta:async ({parola}) => parola === "candela" ? {esatta:true, pct:100} : {esatta:false, pct:30}
  }};
  for (const id of ["Ada", "Bea"]) M.entra(s,{id, chiave:id, nome:id, ora:1});
  await M.avvia(s,ctx);
  if (s.fase === "presenta") await M.avanti(s,ctx);
  assert.equal(s.fase, "gioco");
  return {s,ctx};
}

test("Party, una risposta dopo lo zero non modifica il risultato in attesa del timer", async () => {
  const {s,ctx} = await serata();
  ctx.ora = s.scadenza - 1;
  assert.ok((await M.azione(s,"Ada",{testo:"sole"},ctx)).ok);
  ctx.ora++;
  assert.ok((await M.azione(s,"Bea",{testo:"candela"},ctx)).errore);
  await M.scaduto(s,ctx);
  assert.deepEqual(s.giocatori.map(g=>g.punti), [60,0]);
});

test("Party, il registro del round riporta i punti effettivi col moltiplicatore", async () => {
  const {s,ctx} = await serata();
  for (const g of s.giocatori) await M.azione(s, g.id, {testo:"candela"},ctx);
  const tv = M.vista(s,null,ctx.formati,ctx.ora);
  assert.deepEqual(tv.giocatori.map(g=>g.ultimiPunti), [300,200]);
  assert.deepEqual(s.storia[0].punti, {Ada:300, Bea:200});
});

for (const [modo, resa, atteso] of [
  ["classica", false, [[535,1000],[520,1000]]],
  ["classica", true, [[500,1000],[500,1000]]],
  ["classificata", false, [[525,1016],[500,984]]],
  ["classificata", true, [[525,1016],[500,984]]],
]) {
  test("Duello " + modo + ", " + (resa ? "resa" : "soluzione") + " e reinvio del risultato", async () => {
    const {a, utenti:[u,v], saldi} = await partita(2);
    const via = modo === "classica" ? "duello-classica-cerca" : "duello-cerca";
    const cerca = async g => (await api(a, g, via, {enigma:percorsi.classica[0]})).j.duello;
    const {codice} = await cerca(u);
    const d = await cerca(v);
    assert.equal(d.codice, codice);
    const dati = resa ? {codice, arreso:true} : {codice, risolta:true, parola:enigmi.get(d.enigma).parola, tentativi:1};
    for (let i=0; i<2; ++i) {
      const risultato = await api(a, resa ? v : u, "duello-mossa", dati);
      assert.equal(risultato.j.duello.vincitore, u.nick);
      assert.deepEqual(await saldi(), atteso);
    }
  });
}

for (const [modo, valori, punti, premi] of [
  ["2v2", [80,70,30,10], [1,0,1,0], [40,0,40,0]],
  ["2v2", [80,70,20,30], [0,0,0,0], [0,0,0,0]],
  ["battaglia", [75,75,60,55], [10,10,6,5], [60,60,20,0]],
  ["battaglia", [85,75,60,55], [10,8,6,5], [60,40,20,0]],
]) {
  test(modo + ", premi a saldo e classifica con punteggi " + punti.join("/"), async () => {
    const {a, utenti, saldi} = await partita(4);
    const s = {modo, codice:"12345", round:0, mosse:{}, inizio:0, esiti:[], enigmi:["primo","secondo"],
      giocatori:utenti.map((u,i) => ({id:u.id, nick:u.nick, punti:0, risolte:1, squadra:i%2 ? "B" : "A"}))};
    s.mosse[0] = Object.fromEntries(utenti.map(u => [u.id, {risolta:true, ms:10000}]));
    await a.U.avanzaStanza(s);
    assert.equal(s.round, 1);
    const prima = s.giocatori.map(g=>g.punti);
    s.inizio = 0;
    s.mosse[1] = Object.fromEntries(utenti.map((u,i)=>[u.id, {best:valori[i], arreso:true}]));
    for (let i=0; i<2; ++i) {
      await a.U.avanzaStanza(s);
      assert.equal(s.finito, true);
      assert.deepEqual(s.giocatori.map((g,i)=>g.punti-prima[i]), punti);
      assert.deepEqual(await saldi(), premi.map(p=>[500+p,1000]));
    }
  });
}

test("20 Classiche consecutive, tetto giornaliero e nuovo giorno di Roma", async () => {
  const {a, utenti:[u,v], saldi} = await partita(2);
  const cerca = async (g, enigma) => (await api(a, g, "duello-classica-cerca", {enigma})).j.duello;
  for (let i=1; i<=21; ++i) {
    if (i===21) a.orologio.ora += 86400000;
    const enigma = percorsi.classica[i-1];
    const {codice} = await cerca(u, enigma);
    const d = await cerca(v, enigma);
    assert.equal(d.codice, codice);
    const esito = await api(a,u,"duello-mossa",{codice, risolta:true, parola:enigmi.get(d.enigma).parola, tentativi:1});
    assert.equal(esito.j.duello.vincitore, u.nick);
    assert.deepEqual(await saldi(), [[i===21 ? 1135 : 500+Math.min(i*35,600),1000],[500+i*20,1000]]);
    a.orologio.ora += 60000;
  }
});

test("Ritiro avversari, serve una soluzione e valgono al massimo cinque premi stanza", async () => {
  const {a, utenti, saldi} = await partita(4);
  for (let i=0; i<=6; ++i) {
    const modo = i % 2 ? "battaglia" : "2v2";
    const s = {modo, codice:String(12345+i), round:1, mosse:{}, inizio:0, esiti:[], enigmi:["primo","secondo"],
      giocatori:utenti.map((u,j) => ({
        id:u.id, nick:u.nick, punti:0, squadra:j%2 ? "B" : "A",
        risolte:j===2 || i===0 ? 0 : 1, uscito:j%2===1 || (modo==="battaglia" && j!==0),
      }))};
    await a.U.avanzaStanza(s);
    assert.equal(s.motivo, "ritiro");
    assert.equal(s.vince, modo==="2v2" ? "A" : utenti[0].nick);
    const premio = [0,60,100,160,200,260,260][i];
    assert.deepEqual(await saldi(), [[500+premio,1000],[500,1000],[500,1000],[500,1000]]);
  }
});
