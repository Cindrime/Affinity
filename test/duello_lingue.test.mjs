// Duelli e tornei in più lingue (7/12/2026): stessa parola per tutti, indizi e risposta nella lingua di ciascuno.
import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {enigmi, percorsi, inLingua, rispostaEsatta, enigmiV2, scegliDuello} from '../eco/percorsi.js';

const api=(a,u,rotta,corpo)=>a.chiama('/api/acc/'+rotta,{token:u.token,corpo});
const LINGUE=['it','en','es','pt','fr','de'];

test('Classica: il 409 di attesa usa la lingua del giocatore', async (t) => {
  const attesa = {
    it: 'In attesa del secondo giocatore.',
    en: 'Waiting for the second player.',
    es: 'Esperando al segundo jugador.',
    fr: 'En attente du deuxième joueur.',
    de: 'Warten auf den zweiten Spieler.',
    pt: 'Aguardando o segundo jogador.',
  };
  for (const [lingua, errore] of Object.entries(attesa)) {
    await t.test(lingua, async () => {
      const a = crea();
      const u = await a.giocatore('Attesa' + lingua);
      const ricerca = await api(a, u, 'duello-classica-cerca', { lingua });
      assert.equal(ricerca.status, 200);
      const { codice } = ricerca.j.duello;
      const risposta = await api(a, u, 'duello-mossa', { codice });
      assert.equal(risposta.status, 409);
      assert.equal(risposta.j.errore, errore);
    });
  }
});

test('il catalogo ha le traduzioni: montagna in 6 lingue', () => {
  const e=[...enigmi.values()].find(x=>x.parola==='montagna');
  assert.ok(e && e.lingue, 'montagna ha le lingue');
  assert.deepEqual(inLingua(e,'de').forme.includes('berg'), true);
  assert.equal(inLingua(e,'it'), e);
  const tutti=[...percorsi.classificata, ...percorsi.classica].map(id=>enigmi.get(id));
  const senza=tutti.filter(x=>!x.lingue || Object.keys(x.lingue).length<5);
  assert.equal(senza.length, 0, 'tutti gli enigmi dei duelli hanno le 5 lingue: '+senza.map(x=>x.id));
});

test('risposte: esatte in italiano, senza accenti nelle altre lingue', () => {
  assert.equal(rispostaEsatta(['papà'],'papa'), false);
  assert.equal(rispostaEsatta(['montaña'],'montana','es'), true);
  assert.equal(rispostaEsatta(['brücke'],'brucke','de'), true);
  assert.equal(rispostaEsatta(['straße'],'strasse','de'), true);
});

async function duello(a, ita, ted, enigma) {
  const st=a.U.ctx.storage;
  const d=(await api(a,ita,'duello-cerca',{enigma, lingua:'it'})).j.duello;
  const x=await st.get('dl:'+d.codice); x.t-=1000; await st.put('dl:'+d.codice,x);
  const d2=(await api(a,ted,'duello-cerca',{enigma, lingua:'de'})).j.duello;
  assert.equal(d2.codice,d.codice,'stessa partita');
  return d2;
}

test('italiano contro tedesco sullo stesso enigma del catalogo: vale la risposta tedesca', async () => {
  const a=crea(), ita=await a.giocatore('Roma'), ted=await a.giocatore('Berlin');
  const id=percorsi.classificata.find(i=>enigmi.get(i).lingue?.de);
  const d=await duello(a,ita,ted,id);
  assert.equal(d.enigma,id,'enigma proposto non sostituito');
  const e=enigmi.get(id), de=e.lingue.de.accettate[0];
  // la parola italiana non vale per il tedesco
  let r=(await api(a,ted,'duello-mossa',{codice:d.codice,risolta:true,parola:e.parola,lingua:'de'})).j.duello;
  if (de!==e.parola) assert.equal(r.vincitore,'');
  r=(await api(a,ted,'duello-mossa',{codice:d.codice,risolta:true,parola:de,lingua:'de'})).j.duello;
  assert.equal(r.vincitore,'berlin');
});

test('il tedesco vince con la sua parola, l’italiano con la sua (montagna)', async () => {
  const a=crea(), ita=await a.giocatore('Roma2'), ted=await a.giocatore('Berlin2');
  const id=[...enigmi.values()].find(x=>x.parola==='montagna').id;
  // montagna è nel catalogo: se non è nel pool classificato si prova con la Classica amichevole
  const rotta=percorsi.classificata.includes(id)?'duello-cerca':'duello-classica-cerca';
  const st=a.U.ctx.storage;
  const d=(await api(a,ita,rotta,{enigma:id,lingua:'it'})).j.duello;
  const x=await st.get('dl:'+d.codice); x.t-=1000; await st.put('dl:'+d.codice,x);
  const d2=(await api(a,ted,rotta,{enigma:id,lingua:'de'})).j.duello;
  assert.equal(d2.codice,d.codice);
  const enig=d2.enigma, e=enigmi.get(enig);
  for (const [lg,parola,vince] of [['de',e.parola,false],['de',inLingua(e,'en').parola,false]]) {
    if (parola===inLingua(e,'de').parola) continue;
    const r=(await api(a,ted,'duello-mossa',{codice:d.codice,risolta:true,parola,lingua:lg})).j.duello;
    assert.equal(r.vincitore==='berlin2',vince, lg+' '+parola);
  }
  const r=(await api(a,ita,'duello-mossa',{codice:d.codice,risolta:true,parola:e.parola,lingua:'it'})).j.duello;
  assert.equal(r.vincitore,'roma2');
});

test('gli enigmi v2 in 6 lingue entrano nel duello e arrivano già tradotti', async () => {
  const a=crea(), ita=await a.giocatore('Roma3'), ted=await a.giocatore('Berlin3');
  const lingue=Object.fromEntries(LINGUE.map(c=>[c,{accettate:[{it:'bradipo',en:'sloth',es:'perezoso',pt:'preguiça',fr:'paresseux',de:'faultier'}[c]],indizi:[1,2,3,4,5].map(i=>c+' indizio '+i)}]));
  const st=a.R.ctx.storage;
  await st.put('q:000000901',{id:'aehtra-901',parola:'bradipo',forme:['bradipi'],indizi:[1,2,3,4,5].map(i=>'it indizio '+i),stato:'ok',origine:'mira-v2',portata:'internazionale',lingue});
  await st.put('q:000000902',{id:'aehtra-902',parola:'solo5',indizi:['a','b','c','d','e'],stato:'ok',origine:'mira-v2',lingue:{it:lingue.it}});
  const d=await duello(a,ita,ted,'aehtra-901');
  assert.equal(d.enigma,'aehtra-901','il v2 non viene sostituito');
  assert.ok(enigmiV2.has('aehtra-902'),'con una lingua sola entra, per chi gioca in quella (test/enigmi_lingue_parziali.test.mjs)');
  assert.equal(d.enigmaDati.parola,'faultier');
  assert.equal(d.enigmaDati.indizi[0],'de indizio 1');
  const vi=(await api(a,ita,'duello-stato',{codice:d.codice})).j.duello;
  assert.equal(vi.enigmaDati.indizi[0],'it indizio 1');
  let r=(await api(a,ted,'duello-mossa',{codice:d.codice,risolta:true,parola:'bradipo',lingua:'de'})).j.duello;
  assert.equal(r.vincitore,'');
  r=(await api(a,ted,'duello-mossa',{codice:d.codice,risolta:true,parola:'Faultier',lingua:'de'})).j.duello;
  assert.equal(r.vincitore,'berlin3');
  // il pool classificato ora contiene anche il v2
  let visto=false; for (let i=0;i<3000 && !visto;i++) visto=scegliDuello(false,null)==='aehtra-901';
  assert.ok(visto);
});

test('i dieci enigmi di Solo valgono anche risolti in tedesco', async () => {
  const a=crea(), u=await a.giocatore('Muenchen',{esperto:false});
  const soluzioni=Object.fromEntries(percorsi.solo.map(id=>[id,inLingua(enigmi.get(id),'de').parola]));
  const r=await api(a,u,'percorso',{soluzioni,lingua:'de'});
  assert.equal(r.j.solo.length,10);
});
