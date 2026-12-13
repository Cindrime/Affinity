import {crea} from '../test/ambiente.mjs';
import assert from 'node:assert/strict';
import {performance} from 'node:perf_hooks';
globalThis.fetch=async()=>{throw Error('Rete disattivata')};
const a=crea(), st=a.U.ctx.storage, capo=await a.giocatore('capo',{admin:true});
for(let i=0;i<10000;i++){
  const id=i===0?capo.id:'finto'+i;
  if(i) await st.put('u:'+id,{id,nick:id,creato:'2026-12-01T12:00:00Z'});
  await st.put('el:'+id,1000+i%1500);
  await st.put('d:'+id,{dati:{nativa:{punti:i,monete:100}}});
}
assert.equal((await st.list({prefix:'u:'})).size,10000);
console.log('| Percorso | Prima richiesta (ms) | Mediana (ms) | Massimo (ms) |');
console.log('|---|---:|---:|---:|');
for(const path of ['gestione/utenti','gestione/pareri','gestione/imbuto','gestione/errori','acc/classifica']){
  const misure=[];
  for(let i=0;i<11;i++){
    const t=performance.now();
    const r=await a.chiama('/api/'+path,{token:capo.token});
    misure.push(performance.now()-t);
    assert.equal(r.status,200);
    assert.ok(r.j);
    if(path==='gestione/utenti'||path==='acc/classifica') assert.equal(r.j.totale,10000);
  }
  const prima=misure[0];
  misure.sort((a,b)=>a-b);
  console.log('| /api/'+path+' | '+[prima,misure[5],misure.at(-1)].map(n=>n.toFixed(2)).join(' | ')+' |');
}
