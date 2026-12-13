import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Dopo la cancellazione non restano dati del giocatore nelle viste condivise',async()=>{
  const a=crea(),st=a.U.ctx.storage;
  const g=await a.giocatore('cancellato'),altro=await a.giocatore('osservatore');
  const dati=await st.get('u:'+g.id);
  await st.put('u:'+g.id,{...dati,nome:'NomeSintetico',impronta:'ImprontaSintetica'});
  await st.put('el:'+g.id,1500);
  const vista=(via,corpo)=>a.chiama('/api/acc/'+via,{token:altro.token,corpo});
  const rotte=[['profilo-pubblico',{nick:g.nick},404],['classifica',{tipo:'livello'},200],['amici',{},200],['attivita-amici',{},200]];
  for(const [via,corpo] of rotte.slice(0,2)) assert.ok(JSON.stringify((await vista(via,corpo)).j).includes(g.nick));
  assert.equal((await a.chiama('/api/acc/elimina-account',{token:g.token,corpo:{conferma:'ELIMINA'}})).status,200);
  for(const [via,corpo,stato] of rotte){
    const r=await vista(via,corpo);
    assert.equal(r.status,stato);
    for(const segno of [g.nick,g.token,g.id,'NomeSintetico','ImprontaSintetica','cancellato@prova.it'])
      assert.ok(!JSON.stringify(r.j).includes(segno),via);
  }
});
