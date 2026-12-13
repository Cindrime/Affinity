import test from 'node:test';
import assert from 'node:assert/strict';
import {crea,storage} from './ambiente.mjs';
import {supera,gestisciLimiti} from '../eco/limiti_scritture.js';
const cfg={version:1,attivo:true,pareri:2,segnalazioni:2,amicizie:2,inviti:2};
test('spento, due richieste concorrenti ammesse, terza bloccata e nuovo giorno',async()=>{
  const st=storage();
  for(const k of ['pareri','segnalazioni','amicizie','inviti']){
    const prova=(id='a',g='2026-12-13')=>supera(st,id,k,g);
    await st.put('cfg:limiti-scritture',{...cfg,attivo:false});
    assert.equal(await prova(),false);
    await st.put('cfg:limiti-scritture',cfg);
    assert.deepEqual(await Promise.all([prova(),prova(),prova()]),[false,false,true]);
    assert.equal(await prova('b'),false);
    assert.equal(await prova('a','2026-12-14'),false);
  }
});
test('pannello, limiti condivisi per le segnalazioni e cambio giorno a Roma',async t=>{
  const fine=Date.parse('2026-12-13T23:00:00Z');
  t.mock.timers.enable({apis:['Date'],now:fine-1000});
  const a=crea(), st=a.U.ctx.storage;
  const {token}=await a.giocatore('Viola');
  await a.giocatore('Luna');
  const url='/api/admin/limiti-scritture';
  assert.equal((await a.chiama(url)).status,403);
  const salva=(n,origin='https://x')=>gestisciLimiti(new Request('https://x'+url+'?k=k',{
    method:'POST',headers:{origin},body:new URLSearchParams({...cfg,attivo:1,inviti:n})
  }),st,'k');
  assert.equal((await salva(1,'https://y')).status,403);
  assert.equal((await salva(0)).status,400);
  assert.equal((await salva(2)).status,303);
  const invia=async p=>(await a.chiama('/api/acc/'+p,{token,corpo:{testo:'Problema di prova',nick:'Luna',codice:'Luna',stelle:4}})).status;
  assert.equal(await invia('giocatore-segnala'),200);
  assert.equal(await invia('segnala-problema'),200);
  assert.equal(await invia('giocatore-segnala'),429);
  for(const p of ['parere','amico-aggiungi']){
    for(const n of [200,200,429]) assert.equal(await invia(p),n);
  }
  t.mock.timers.setTime(fine);
  assert.equal(await invia('giocatore-segnala'),200);
});
