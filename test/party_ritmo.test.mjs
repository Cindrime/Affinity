import test from "node:test";
import assert from "node:assert/strict";
import formati from "../party/formati.json" with { type: "json" };
import * as M from "../eco/party_motore.js";

function prepara(ritmoAttivo, personalizza) {
  const cat = structuredClone(formati);
  const s = M.nuovaStanza({ codice: "12345", formati: cat, ora: 1 });
  s.serata = "classica";
  s.ritmoAttivo = ritmoAttivo;
  for (let i=0;i<4;i++) M.entra(s,{id:"g"+i,nome:"Demo"+i,ora:1});
  if (personalizza) Object.assign(M.definizioneSerata(s,cat).round[0],personalizza);
  const ctx = { formati:cat,ora:100,rnd:()=>0.23,servizi:{
    enigma:async()=>({id:"a",parola:"luna",indizi:["maree","notte","cielo"]}),
    vicinanza:async()=>50,
    valuta:async()=>({pct:100,esatta:true}),
  }};
  return {s,ctx};
}

async function simula(ritmo, personalizza) {
  const {s,ctx} = prepara(ritmo,personalizza);
  const tempi = [], azioni = [], fasi = [];
  let pause = 0;
  await M.avvia(s,ctx);
  while (s.fase !== "fine") {
    assert.ok(tempi.length < 60 && s.scadenza > ctx.ora);
    const tv=M.vista(s,null,ctx.formati,ctx.ora);
    for(const g of s.giocatori) assert.equal(M.vista(s,g,ctx.formati,ctx.ora).scadenza,tv.scadenza);
    const sec=(s.scadenza-ctx.ora)/1000;
    tempi.push(sec);
    fasi.push(s.fase);
    if(["presenta","classifica","svela"].includes(s.fase)) pause+=sec;
    else azioni.push(sec);
    ctx.ora=s.scadenza;
    await M.scaduto(s,ctx);
  }
  assert.equal(s.storia.length,6);
  return {pause,tempi,azioni,fasi};
}
test("Party • sei round con quattro telefoni, stesse azioni e classifica abbreviata", async t=>{
  const prima=await simula(false), dopo=await simula(true);
  assert.deepEqual(dopo.fasi,prima.fasi);
  assert.deepEqual(dopo.azioni,prima.azioni);
  assert.equal(prima.pause,192);
  assert.ok(dopo.pause < 135);
  t.diagnostic("Pause in secondi, senza risposte: "+prima.pause+" → "+dopo.pause);
  const manuale=await simula(true,{presentaSecondi:12,svelaSecondi:17,classificaSecondi:8});
  assert.deepEqual(manuale.tempi.slice(0,4),[12,90,17,8]);
});
test("Party • sorpasso al primo posto, tempo per leggerlo e nessuna anticipazione",async()=>{
  const {s,ctx}=prepara(true,{presentaSecondi:0});
  s.giocatori[0].punti=1;
  await M.avvia(s,ctx);
  await M.azione(s,"g3",{testo:"luna"},ctx);
  await M.avanti(s,ctx);
  assert.equal(s.fase,"svela");
  const tv=()=>M.vista(s,null,ctx.formati,ctx.ora);
  assert.equal(tv().risalite,undefined);
  await M.avanti(s,ctx);
  assert.equal(s.fase,"classifica");
  assert.equal(tv().risalite.g3,1);
  assert.equal(s.scadenza-ctx.ora,9000);
  await M.avanti(s,ctx);
  assert.equal(tv().risalite,undefined);
});

test("Party • testo lungo, più tempo per leggere senza cambiare voti e punteggi",async()=>{
  async function scrivi(testo) {
    const {s,ctx}=prepara(true,{tipo:"scrivi_vota",presentaSecondi:0,secondi:55,secondiVoto:25});
    await M.avvia(s,ctx);
    assert.equal(s.scadenza-ctx.ora,55000);
    for(let i=0;i<4;i++) await M.azione(s,"g"+i,{testo:testo+i},ctx);
    assert.equal(s.fase,"vota");
    assert.equal(s.scadenza-ctx.ora,25000);
    for(let i=0;i<4;i++) await M.azione(s,"g"+i,{voto:"g"+((i+1)%4)},ctx);
    assert.equal(s.fase,"svela");
    assert.deepEqual(s.giocatori.map(g=>g.punti),[50,50,50,50]);
    return s.scadenza-ctx.ora;
  }
  assert.ok(await scrivi("Un fine settimana sulla luna in compagnia degli amici ") > await scrivi("Ciao"));
});

test("Party • i round saltati non spostano l’anteprima del prossimo titolo",async()=>{
  const {s,ctx}=prepara(true,{minGiocatori:8});
  const lista=M.definizioneSerata(s,ctx.formati).round;
  lista[2].minGiocatori=8;
  lista[3]={tipo:"indovina",titolo:"Quarto round",testo:"Indovina la parola."};
  await M.avvia(s,ctx);
  assert.equal(s.indice,1);
  for(let i=0;i<5 && s.fase!=="classifica";i++) await M.avanti(s,ctx);
  assert.equal(s.fase,"classifica");
  const tel=()=>M.vista(s,s.giocatori[0],ctx.formati,ctx.ora);
  assert.equal(tel().numeroRound,1);
  assert.equal(tel().prossimoTitolo,lista[3].titolo);
  await M.avanti(s,ctx);
  assert.equal(tel().round.titolo,lista[3].titolo);
});
