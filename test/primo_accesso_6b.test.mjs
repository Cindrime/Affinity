import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import worker from '../eco/worker_avventure.js';

const esempi={
  it:['Una sfida su Allusive','La luna','Guarda il cielo.'],
  en:['A challenge on Allusive','The moon','Look at the sky.'],
  es:['Un reto en Allusive','La luna','Mira el cielo.'],
  fr:['Un défi sur Allusive','La lune','Regarde le ciel.'],
  de:['Eine Herausforderung bei Allusive','Der Mond','Schau in den Himmel.'],
  pt:['Um desafio no Allusive','A lua','Olhe para o céu.']
};
const lingue=Object.fromEntries(Object.entries(esempi).map(([l,[,titolo,testo]])=>[l,{titolo,testo}]));
for(const [l,[sfida,titolo,testo]] of Object.entries(esempi)){
  test('Nuovo giocatore · '+l,async()=>{
    const a=crea();
    const g=await a.giocatore('nuovo'+l,{esperto:false});
    const headers={'accept-language':l==='pt'?'pt-BR':l};
    const pagina=await worker.fetch(new Request('https://example.org/e/demo',{headers}),a.env,{waitUntil(){}});
    const html=await pagina.text();
    assert.ok(html.includes('<html lang="'+l+'">'));
    assert.ok(html.includes('property="og:title" content="'+sfida+'"'));
    await a.R.ctx.storage.put('di:2026-W40',{settimana:'2026-W40',...lingue.it,lingue,quando:new Date().toISOString()});
    const diario=await a.chiama('/api/diario',{token:g.token,intestazioni:headers});
    assert.equal(diario.status,200);
    const p=diario.j.pagine[0];
    assert.deepEqual([p.lingua,p.titolo,p.testo],[l,titolo,testo]);
    assert.equal(p.lingue,undefined);
    await a.U.ctx.storage.put('el:'+g.id,1500);
    const classifica=await a.chiama('/api/acc/classifica',{token:g.token,corpo:{tipo:'livello',lingua:l}});
    assert.equal(classifica.status,200);
    assert.equal(classifica.j.classifica[0].lingua,l);
  });
}
