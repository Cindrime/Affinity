import test from "node:test";
import assert from "node:assert/strict";
import formati from "../party/formati.json" with { type: "json" };
import * as M from "../eco/party_motore.js";
import { Party, rottaParty } from "../eco/party.js";
import { storage } from "./ambiente.mjs";

const servizi = { enigma: async ({usati}) =>
  ({id: "e" + usati.length, parola: "candela", forme: ["candele"], indizi: ["Segreto"]}) };

async function sala(n = 4) {
  const ctx = { ora: 500, formati, rnd: () => 0, servizi };
  const s = M.nuovaStanza({ codice: "12345", ...ctx });
  s.serata = "asta";
  for (let i=0; i<n; i++) M.entra(s,{ id: "g"+i, nome: "Utente"+i, ora: ctx.ora });
  await M.avvia(s,ctx);
  const scade = () => { ctx.ora = s.scadenza; return M.scaduto(s,ctx); };
  await scade();
  const vista = i => M.vista(s, s.giocatori[i], formati, ctx.ora);
  const invia = (i, testo, scelta = vista(i).round.turno) => M.azione(s, "g"+i, {testo, scelta}, ctx);
  return { s, ctx, vista, scade, invia };
}

test("Asta · due capitani e una sola risposta, offerta decrescente, segreto privato", async () => {
  const {s, vista, invia, scade} = await sala();
  const segreto = () => {
    for (const i of [undefined, 2, 3]) assert.doesNotMatch(JSON.stringify(vista(i)), /candel/i);
    for (const i of [0,1]) assert.equal(vista(i).round.parola, "candela");
  };
  segreto();
  const primo = vista().round.turno;
  assert.ok((await invia(1,"4")).errore);
  assert.ok((await invia(0,"6")).errore);
  await invia(0,"5");
  assert.ok((await invia(1,"5")).errore);
  await invia(1,"4");
  assert.ok((await invia(0,"passo",primo)).errore);
  await invia(0,"3");
  await invia(1,"passo");
  assert.equal(s.fase, "gioco");
  assert.equal(vista().round.offerta, 3);
  assert.ok((await invia(1,"luce")).errore);
  for (const x of ["un due tre quattro","candelA","càndelè","c a ndela","sole+miele","portaCandele","can dela"]) {
    assert.ok((await invia(0,x)).errore,x);
  }
  await invia(0,"Cera compleanno fiamma");
  assert.equal(s.fase, "ultima");
  assert.deepEqual(vista().round.indizi, ["Cera","compleanno","fiamma"]);
  segreto();
  for (const i of [0,1,3]) assert.ok((await invia(i,"candela")).errore);
  await invia(2," CANDELE ");
  assert.equal(s.fase, "svela");
  assert.equal(vista().round.parola,"candela");
  assert.deepEqual(s.giocatori.map(g=>g.punti),[100,0,100,0]);
  assert.ok((await invia(2,"candele")).errore);
  await scade(); await scade();
  assert.deepEqual(vista().round.capitani,["g2","g3"]);
  assert.equal(vista().round.tocca,1);
  assert.equal(vista(0).round.parola, undefined);
  await invia(3,"1");
  assert.equal(s.fase,"gioco");
  await invia(3,"cera");
  await invia(1,"lampada");
  assert.equal(vista().round.vince,0);
  await scade(); await scade();
  await invia(0,"passo"); await invia(1,"passo");
  assert.equal(vista().round.vince,null);
  await scade();
  assert.equal(s.fase,"fine");
  assert.deepEqual(vista().squadreAsta.map(x=>x.punti),[200,0]);
});

test("Asta · un’offerta allo scadere, una rinuncia e un silenzio",async () => {
  const {s,ctx,vista,scade,invia} = await sala(5);
  ctx.ora = s.scadenza;
  assert.ok((await invia(0,"2")).errore);
  await scade();
  await invia(1,"4");
  assert.equal(s.fase,"gioco");
  await scade();
  assert.equal(vista().round.vince,0);
  // Il lato con tre persone non ottiene il triplo dei punti.
  assert.deepEqual(vista().squadreAsta.map(x=>x.punti),[100,0]);
  await scade(); await scade();
  await invia(3,"2");
  await scade();
  await invia(3,"fuoco");
  await scade();
  assert.equal(vista().round.vince,0);
  assert.equal(vista().round.risposta,null);
  await scade(); await scade();
  await scade(); await scade(); await scade();
  assert.equal(s.fase,"fine");
  assert.deepEqual(vista().squadreAsta.map(x=>x.punti),[200,0]);
});

test("Party HTTP · soglia dei quattro, rientro dal telefono dopo riavvio del server e rivincita",async () => {
  const ctx = {storage:storage(), getWebSockets:()=>[]};
  const crea = () => Object.assign(new Party(ctx,{}),{servizi});
  let p = crea();
  const post = async (path,body) => (await p.fetch(new Request("https://party/"+path,{method:"POST",body:JSON.stringify(body)}))).json();
  const tv = {ruolo:"tv",chiave:(await post("init",{codice:"24680"})).tv};
  const az = (who,t,extra={}) => post("azione",{...who,azione:{t,...extra}});
  const telefoni = [];
  for (let i=0;i<4;i++) {
    const {id,chiave} = await az({},"entra",{nome:"Utente"+i});
    telefoni.push({ruolo:"tel",id,chiave});
    if (i===2) {
      await az(tv,"serata",{id:"asta"});
      assert.ok((await az(tv,"avvia")).errore);
    }
  }
  await az(tv,"avvia");
  const st = (await az(tv,"avanti")).stato;
  assert.equal(st.fase,"scelta");
  assert.ok((await az(tv,"avanti")).errore);
  await az(telefoni[0],"scelta",{scelta:st.round.turno,testo:"1"});
  p = crea();
  const v = (await az(telefoni[0],"ciao")).stato;
  assert.equal(v.fase,"gioco");
  assert.equal(v.round.parola,"candela");
  assert.equal((await az(telefoni[1],"ciao")).stato.round.parola,"candela");
  assert.doesNotMatch(JSON.stringify(await az(telefoni[2],"ciao")),/candel/i);
  assert.ok((await az({...telefoni[0],chiave:"falsa"},"ciao")).errore);
  const indizio = (await az(telefoni[0],"risposta",{scelta:v.round.turno,testo:"cera"})).stato;
  const esito = (await az(telefoni[2],"risposta",{scelta:indizio.round.turno,testo:"candela"})).stato;
  assert.equal(esito.squadreAsta[0].punti,100);
  for (let i=0;i<12 && p.s.fase!=="fine";i++) {
    p.adesso=()=>p.s.scadenza;
    await p.alarm();
  }
  assert.equal(p.s.fase,"fine");
  p.adesso=Date.now;
  const rivincita = (await az(tv,"rivincita")).stato;
  assert.equal(rivincita.squadreAsta,undefined);
  assert.equal(rivincita.fase,"attesa");
});

test("Party · interruttore spento, asta nascosta e non selezionabile via API",async () => {
  const env = {ASPETTO:{idFromName:x=>x,get:()=>({fetch:()=>Response.json({regole:{"funzioni.party_asta":{valore:false}}})})}};
  const cfg = await (await rottaParty(new Request("https://localhost/api/party/config"),env)).json();
  assert.ok(cfg.attivo && !cfg.serate.some(x=>x.id==="asta"));
  const p = new Party({storage:storage(),getWebSockets:()=>[]},env);
  const avvio = await (await p.fetch(new Request("https://party/init",{method:"POST",body:'{"codice":"13579"}'}))).json();
  const tv = {ruolo:"tv",chiave:avvio.tv};
  const st = await p.gestisci({...tv,azione:{t:"ciao"}});
  assert.ok(!st.stato.serate.some(x=>x.id==="asta"));
  assert.ok((await p.gestisci({...tv,azione:{t:"serata",id:"asta"}})).errore);
});

test("Asta · quattro telefoni online ma uno solo in Luna, rientro senza cambiare squadra", async () => {
  let ora = 50000;
  const p = Object.assign(new Party({ storage: storage(), getWebSockets: () => [] }, {}), {
    servizi, adesso: () => ora,
  });
  const tv = { ruolo: "tv", chiave: (await (await p.fetch(new Request("https://party/init", {
    method: "POST", body: '{"codice":"13579"}',
  }))).json()).tv };
  const az = (who,t,extra={}) => p.gestisci({...who,azione:{t,...extra}});
  const telefoni = [];
  for (let i=0;i<5;i++) {
    const {id,chiave} = await az({}, "entra", {nome: "Amico" + i});
    telefoni.push({ruolo:"tel",id,chiave});
  }
  await az(tv,"serata",{id:"asta"});
  async function disconnettiLuna() {
    ora += 16000;
    for (const i of [0,2,3,4]) await az(telefoni[i],"ciao");
  }
  await disconnettiLuna();
  assert.match((await az(tv,"avvia")).errore,/Luna/);
  assert.equal(p.s.fase,"attesa");
  await az(telefoni[1],"ciao");
  await az(tv,"avvia");
  await disconnettiLuna();
  const st = (await az(tv,"avanti")).stato;
  assert.equal(st.round.attesa,"Luna");
  assert.doesNotMatch(JSON.stringify(st.round),/candela/);
  for (const campo of ["turno","capitani","portavoce","parola"]) assert.equal(st.round[campo],undefined);
  assert.ok((await az(telefoni[0],"scelta",{testo:"1"})).errore);
  const query = new URLSearchParams(telefoni[1]);
  const {stato} = await (await p.fetch(new Request("https://party/stato?" + query))).json();
  assert.equal(stato.io.id,telefoni[1].id);
  assert.deepEqual(stato.round.capitani,telefoni.slice(0,2).map(t => t.id));
  assert.equal(stato.round.parola,"candela");
  assert.equal(stato.scadenza,ora + 15000);
  assert.equal((await az(tv,"ciao")).stato.round.parola,undefined);
  assert.equal((await az(telefoni[3],"ciao")).stato.round.parola,undefined);
});

test("Asta · un assente non prende il posto di un compagno online, nessun punto senza coppie",async () => {
  const {s,scade,invia,vista} = await sala(6);
  await invia(0,"passo"); await invia(1,"passo");
  s.giocatori[3].online = false;
  await scade(); await scade();
  const secondo = vista().round;
  assert.deepEqual([secondo.capitani[1],secondo.portavoce[1]].sort(),["g1","g5"]);
  assert.equal(vista(3).round.parola,undefined);
  await scade(); await scade();
  s.giocatori[5].online = false;
  await scade(); await scade();
  assert.equal(vista().round.attesa,"Luna");
  await scade();
  assert.equal(s.fase,"svela");
  assert.doesNotMatch(JSON.stringify(vista()),/candel/i);
  await scade();
  assert.equal(s.fase,"fine");
  assert.deepEqual(s.squadreAsta.map(x => x.punti),[0,0]);
});

test("Asta · ruoli per tutti entro tre round e rotazione anche nelle rivincite",async () => {
  for (let n=4;n<=10;n++) {
    const {s,ctx,scade,vista} = await sala(n);
    const p = new Party({storage:storage(), getWebSockets:()=>[]},{});
    p.s = s;
    p.adesso = () => ctx.ora;
    s.tv = "tv-test";
    const turni = [];
    for (let volta=0;volta<5;volta++) {
      if (volta) {
        for (const g of s.giocatori) g.visto = ctx.ora;
        await p.gestisci({ruolo:"tv",chiave:s.tv,azione:{t:"rivincita"}});
        assert.equal(s.fase,"attesa");
        await M.avvia(s,ctx); await scade();
      }
      const giro = [];
      for (let i=0;i<3;i++) {
        const {capitani,portavoce,tocca} = vista().round;
        assert.equal(tocca,(volta*3+i)%2);
        assert.equal(new Set([...capitani,...portavoce]).size,4);
        giro.push([...capitani,...portavoce]);
        await scade(); await scade(); await scade();
        if (i<2) await scade();
      }
      assert.equal(s.fase,"fine");
      assert.equal(new Set(giro.flat()).size,n);
      if (volta) assert.notDeepEqual(giro,turni.at(-1));
      turni.push(giro);
      for (const {membri} of s.squadreAsta) {
        const gruppo = s.giocatori.filter(g => membri.includes(g.id));
        for (const ruolo of ["capitanoAsta","voceAsta"]) {
          const valori = gruppo.map(g => g[ruolo] || 0);
          assert.ok(Math.max(...valori)-Math.min(...valori)<=1, n+" "+volta+" "+ruolo);
        }
      }
    }
  }
});

test("Asta TV · tasto di avvio coerente con i due lati, attesa e podio senza round",async () => {
  const {runInNewContext} = await import("node:vm");
  const {readFile} = await import("node:fs/promises");
  const window = {};
  runInNewContext(await readFile(new URL("../party/asta.js",import.meta.url),"utf8"),{window});
  const {s, vista, scade} = await sala(5);
  s.giocatori[1].online = false;
  assert.equal(window.astaParty.occorrono(vista()),1);
  while (s.fase !== "fine") {
    if (vista().round.attesa) assert.match(window.astaParty.vista(vista(),null,String),/Luna|sospeso/);
    await scade();
  }
  assert.match(window.astaParty.vista(vista(),null,String),/Parità/);
});

test("Salotto · mimo e disegno si dividono il palco, esclusi i telefoni assenti", async () => {
  const s = M.nuovaStanza({codice:"12345",formati,ora:1});
  for (const id of ["Ada", "Bea", "Ciro", "Dino"]) M.entra(s,{id,nome:id,ora:1});
  s.giocatori[0].online = false;
  const scena = tipo => {
    s.round={tipo};
    M.TIPI[tipo].inizia(s,{tipo,spunti:["luna"]},{ora:100,rnd:()=>0});
    return s.round.dati.artista ?? s.round.dati.protagonista;
  };
  assert.equal(scena("mimo"),"Bea");
  assert.equal(scena("disegno"),"Ciro");
  for (const g of s.giocatori) g.stat={};
  assert.equal(scena("intesa"),"Dino");
  assert.equal(scena("disegno"),"Bea");
  s.giocatori[0].online = true;
  assert.equal(scena("processo"),"Ada");
});
