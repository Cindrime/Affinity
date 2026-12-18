import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {scegli} from '../eco/sfide_giorno_5a.js';

test('60 sfide distinte in ogni lingua con prima lettera fissa',()=>{
  for (const lingua of ['it','en','fr','es','de','pt-BR']) {
    const parole = new Set();
    for(let n=0;n<60;n++) {
      const ora = Date.UTC(2026,0,1+n,12);
      const {soluzione,sfida} = scegli(ora,lingua);
      assert.deepEqual(scegli(ora+3600000,lingua).sfida,sfida);
      assert.equal(sfida.lingua,lingua);
      assert.notEqual(sfida.lettere,soluzione);
      assert.equal(sfida.lettere[0],soluzione[0]);
      assert.deepEqual([...sfida.lettere].sort(),[...soluzione].sort());
      parole.add(soluzione);
    }
    assert.equal(parole.size,60);
  }
});

test('premio unico anche in parallelo e cambio alla mezzanotte romana',async()=>{
  const a=crea(), st=a.U.ctx.storage, path='/api/acc/sfida-giorno';
  a.orologio.ora=Date.parse('2026-07-01T21:59:59Z');
  const {token,id}=await a.giocatore('Anagramma',{monete:100});
  await st.put('cfg:eco',{scritture:true});
  const get=()=>a.chiama(path,{token});
  const {j}=await get();
  assert.equal(j.giorno,'2026-07-01');
  assert.equal(j.soluzione,undefined);
  const invia=(lingua,risposta)=>a.chiama(path,{token,corpo:{giorno:j.giorno,lingua,risposta}});
  assert.equal((await invia('it','?')).j.corretta,false);
  const esiti=await Promise.all(['it','en'].map(l=>invia(l,scegli(a.orologio.ora,l).soluzione)));
  assert.deepEqual(esiti.map(r=>r.j.monete).sort((a,b)=>a-b),[0,10]);
  assert.equal((await st.get('eco:'+id)).monete,110);
  assert.equal((await get()).j.ritirato,true);
  a.orologio.ora+=1000;
  assert.equal((await get()).j.giorno,'2026-07-02');
  assert.equal((await invia('it','?')).status,409);
  await st.put('cfg:sfida-giorno:v1',{attivo:false});
  assert.equal((await get()).status,404);
});

test('risposta senza accenti e altre parole vere con le stesse lettere',async()=>{
  const {rispostaGiusta} = await import('../eco/sfide_giorno_5a.js');
  const s = (soluzione, anche=[]) => ({soluzione, anche});
  assert.equal(rispostaGiusta(s('étoile'),' Etoile '),true);
  assert.equal(rispostaGiusta(s('straße'),'strasse'),true);
  assert.equal(rispostaGiusta(s('lake',['leak']),'leak'),true);
  assert.equal(rispostaGiusta(s('lake',['leak']),'laek'),false);
  assert.equal(rispostaGiusta(s('lake'),null),false);
  // ogni lingua: le alternative hanno le stesse lettere e la stessa prima lettera
  for (const lingua of ['it','en','fr','es','de','pt-BR']) for (let n=0;n<60;n++) {
    const sc = scegli(Date.UTC(2026,0,1+n,12),lingua);
    for (const a of sc.anche) { assert.equal(a[0],sc.soluzione[0]); assert.deepEqual([...a].sort(),[...sc.soluzione].sort()); }
  }
});

test('l\'app chiede la lingua delle lettere e risponde nella stessa',async()=>{
  const a=crea(), st=a.U.ctx.storage;
  a.orologio.ora=Date.parse('2026-12-19T10:00:00Z');
  const {token,id}=await a.giocatore('AnagrammaFr',{monete:0});
  await st.put('cfg:eco',{scritture:true});
  const {j}=await a.chiama('/api/acc/sfida-giorno?lingua=fr',{token});
  assert.equal(j.lingua,'fr');
  const giusta=scegli(a.orologio.ora,'fr').soluzione;
  const senzaAccenti=giusta.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toUpperCase();
  const r=await a.chiama('/api/acc/sfida-giorno',{token,corpo:{giorno:j.giorno,lingua:j.lingua,risposta:senzaAccenti}});
  assert.equal(r.j.corretta,true);
  assert.equal(r.j.monete,10);
  assert.equal((await st.get('eco:'+id)).monete,10);
  await st.put('cfg:sfida-giorno:v1',{version:1,attivo:false});
  assert.equal((await a.chiama('/api/acc/sfida-giorno?lingua=fr',{token})).status,404);
});
