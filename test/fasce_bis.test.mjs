import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {orariQualificazioni} from '../eco/qualificazioni.js';

test('Due fasce successive mantengono iscritti e ticket separati',async()=>{
  const a=crea(),st=a.U.ctx.storage;
  a.orologio.ora=Date.parse('2026-11-30T10:00Z');
  await st.put('cfg:eco',{scritture:true});
  await a.riservaTornei(45);
  const fasce=orariQualificazioni(a.orologio.ora).slice(0,2);
  const gruppi=[];
  async function api(g,rotta,corpo){
    const r=await a.chiama('/api/acc/'+rotta,{token:g.token,corpo});
    assert.equal(r.status,200,rotta);
    return r.j;
  }
  for(const f of fasce){
    const membri=[];
    for(let i=0;i<4;i++){
      const g=await a.giocatore('squadra'+gruppi.length+i,{monete:500});
      const r=await api(g,'qualificazione-iscriviti',{fascia:f.fascia,quota:100});
      membri.push({...g,torneo:r.id});
    }
    gruppi.push(membri);
  }
  assert.notEqual(gruppi[0][0].torneo,gruppi[1][0].torneo);
  for(const [i,membri] of gruppi.entries()){
    const g=membri[0],id=g.torneo;
    assert.deepEqual((await st.get('tr:'+id)).iscritti.map(x=>x.id),membri.map(x=>x.id));
    a.orologio.ora=Date.parse(fasce[i].inizio);
    await api(g,'torneo-stato',{id});
    const t=await st.get('tr:'+id);
    await api(g,'torneo-mossa',{id,indice:0,azione:'apri'});
    a.orologio.ora+=5000;
    await api(g,'torneo-mossa',{id,indice:0,parola:t.enigmi[0].parola,invio:'prova-fascia-'+i});
    a.orologio.ora=Date.parse(t.fine)+1;
    await api(g,'torneo-stato',{id});
    assert.equal((await st.get('tr:'+id)).stato,'concluso');
    for(const [j,squadra] of gruppi.entries()) for(const u of squadra){
      assert.deepEqual(await st.get('ticket-weekend:'+u.id)??[],j<=i&&u===squadra[0]?[u.torneo]:[]);
    }
  }
});
