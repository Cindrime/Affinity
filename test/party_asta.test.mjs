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
