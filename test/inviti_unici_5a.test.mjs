import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Amicizie incrociate e inviti ripetuti anche in posta',async()=>{
  const a=crea(), st=a.U.ctx.storage;
  const x=await a.giocatore('alba'),y=await a.giocatore('luna');
  async function api(u,via,corpo){
    const r=await a.chiama('/api/acc/'+via,{token:u.token,corpo});
    assert.equal(r.status,200,via);
  }
  const aggiungi=(u,v)=>api(u,'amico-aggiungi',{codice:v.nick});
  await Promise.all([aggiungi(x,y),aggiungi(y,x),aggiungi(x,y)]);
  assert.deepEqual(await st.get('am:'+x.id),[y.id]);
  assert.deepEqual(await st.get('am:'+y.id),[x.id]);
  await api(x,'club-crea',{nome:'Alba nuova'});
  const invita=()=>api(x,'club-invita',{nick:y.nick});
  await Promise.all([invita(),invita()]);
  await Promise.all([invita(),invita()]);
  const messaggi=async()=>(await st.get('r:'+y.id)).filter(r=>r.messaggio.includes('Alba nuova'));
  assert.equal((await st.get('cli:'+y.id)).length,1);
  assert.equal((await messaggi()).length,1);
  await api(y,'club-inviti-rifiuta',{nome:'Alba nuova'});
  await invita();
  assert.equal((await messaggi()).length,2);
});
