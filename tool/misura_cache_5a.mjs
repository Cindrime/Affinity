// node --import ./test/registra.mjs tool/misura_cache_5a.mjs
import {crea} from '../test/ambiente.mjs';
import assert from 'node:assert/strict';
import {performance} from 'node:perf_hooks';
globalThis.fetch=async()=>{throw Error('Rete disattivata')};
const a=crea(), {token,id}=await a.giocatore('Ada'), st=a.R.ctx.storage;
const indizi=['uno','due','tre','quattro','cinque'];
const lingue=Object.fromEntries(['it','en','es','pt','fr','de'].map(l=>[l,{accettate:['rosa'],indizi}]));
const giorno=new Intl.DateTimeFormat('sv-SE',{timeZone:'Europe/Rome'}).format(new Date());
await st.put('dy:'+giorno,'aehtra-1');
await st.put('q:000000001',{id:'aehtra-1',stato:'ok',indizi,lingue,parola:'rosa',spiegazioni:[]});
await a.U.ctx.storage.put('el:'+id,1500);
for(let i=0;i<999;i++) {
  const uid='finto'+i;
  await a.U.ctx.storage.put('el:'+uid,i);
  await a.U.ctx.storage.put('u:'+uid,{id:uid,nick:uid,lingua:'it',bloccato:i%13===0});
}
for(const nome of ['daily','classifica']){
  const leggi=()=>nome==='daily'?a.chiama('/api/daily?lingua=it'):a.chiama('/api/acc/classifica',{token,corpo:{tipo:'livello'}});
  const tempi=[[],[]];
  for(let i=0;i<12;i++) for(const attivo of i%2?[1,0]:[0,1]){
    const r=await (nome==='daily'?a.R:a.U).fetch(new Request('https://x/api/admin/cache/'+nome+'?k='+a.env.AFFINITY_TOKEN,
      {method:'POST',headers:{origin:'https://x'},body:new URLSearchParams({attivo,secondi:15})}));
    assert.equal(r.status,303);
    for(let j=0;j<11;j++){
      const t=performance.now(), esito=await leggi(), ms=performance.now()-t;
      assert.equal(esito.status,200);
      if(nome==='daily') assert.equal(esito.j.enigma.parola,'rosa');
      else { assert.equal(esito.j.mia.pos,1); assert.equal(esito.j.classifica.length,100); }
      if(j) tempi[attivo].push(ms);
    }
  }
  console.log(nome,'p95 ms prima/dopo a caldo',tempi.map(v=>v.sort((a,b)=>a-b)[Math.ceil(v.length*.95)-1]));
}
