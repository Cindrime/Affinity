import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {crea} from './ambiente.mjs';
import {leggiContenuto,categorieCopertura} from '../eco/contenuti_versionati_5a.js';

const file=nome=>JSON.parse(readFileSync(new URL('../'+nome,import.meta.url),'utf8'));
const fonte=d=>({ASSETS:{fetch:async()=>Response.json(d)}});

test('I quattro cataloghi reali restano leggibili',async()=>{
  for (const nome of ['categorie.json','difficolta_analisi.json','casi-lingue.json']) {
    const d=file('contenuti/'+nome);
    assert.deepEqual(await leggiContenuto(fonte(d),nome),nome==='difficolta_analisi.json'?d.parole:d);
  }
  const d=file('apps/gioco/assets/dati/categorie.json');
  assert.equal(categorieCopertura(d),d);
});

test('Versione mancante, futura o discordante e struttura errata',async()=>{
  const avvisi=[], log=(...a)=>avvisi.push(a);
  for (const v of [{},{version:2},{version:1,versione:2},{version:'1'},{version:null,versione:1}]) {
    const d={...v,tassonomia:{},parole:{},casi:[],privato:'segreto'};
    for (const n of ['categorie.json','difficolta_analisi.json','casi-lingue.json'])
      assert.equal(await leggiContenuto(fonte(d),n,log),null);
    assert.deepEqual(categorieCopertura(d,log),{parole:{}});
  }
  for (const registro of [null,{version:1,file:{}},{version:1,file:{'casi-lingue.json':{version:2}}}])
    assert.equal(await leggiContenuto(fonte([]),'casi-lingue.json',log,registro),null);
  assert.equal(await leggiContenuto(fonte({version:1,parole:{a:{livello:'segreto'}}}),'difficolta_analisi.json',log),null);
  assert.equal(await leggiContenuto(fonte([null]),'casi-lingue.json',log),null);
  assert.equal(avvisi.length,25);
  assert.doesNotMatch(JSON.stringify(avvisi),/segreto/);
});

test('La rotta categorie mantiene gli extra approvati anche senza base valida',async()=>{
  const a=crea();
  a.env.RACCOLTA.get=()=>({fetch:async()=>Response.json({extra:{Arte:['Teatro']},conteggi:{},proposte:0,senzaCategoria:0})});
  for (const risposta of [()=>new Response('segreto'),()=>new Response('',{status:404}),
    ()=>Response.json({version:1,tassonomia:{Arte:42},parole:{}}),()=>{throw Error('segreto')}]) {
    a.env.ASSETS.fetch=risposta;
    const r=await a.chiama('/api/categorie');
    assert.equal(r.status,200);
    assert.deepEqual(r.j.tassonomia,{Arte:['Teatro']});
    assert.deepEqual(r.j.parole,{});
  }
});
