import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import base from '../eco/promemoria_daily_5a.json' with {type:'json'};

test('Daily in posta a mezzanotte di Roma, cambio ora e doppio accesso',async()=>{
  const a=crea(), st=a.U.ctx.storage;
  a.orologio.ora=Date.parse('2026-03-28T15:00:00Z');
  const {id,token}=await a.giocatore('marta');
  const u=await st.get('u:'+id);
  await st.put('u:'+id,{...u,creato:'2026-01-01T12:00:00Z',lingua:'pt'});
  const salva=nativa=>st.put('d:'+id,{dati:{nativa}});
  const leggi=async()=>{const r=await a.chiama('/api/acc/regali',{token,corpo:{}});assert.equal(r.status,200,r.j?.errore);return r.j.regali};
  await salva({ultimaDaily:'2026-03-28'});
  a.orologio.ora=Date.parse('2026-03-29T21:59:59Z');
  assert.deepEqual(await leggi(),[]);
  a.orologio.ora+=1000;
  await Promise.all([leggi(),leggi()]);
  const posta=await leggi();
  assert.equal(posta.length,1);
  assert.equal(posta[0].messaggio,base.testi['pt-BR']);
  assert.equal(posta[0].monete,0);
  await a.chiama('/api/acc/regali-ok',{token,corpo:{ids:[posta[0].id]}});
  assert.deepEqual(await leggi(),[]);
  a.orologio.ora+=86400000;
  for(const n of [{giorniDaily:{'2026-03-30':1}},{ultimaDaily:'2026-03-31'}]){
    await salva(n);
    assert.deepEqual(await leggi(),[]);
  }
  await salva({});
  await st.put('cfg:posta-daily:v1',{attivo:false});
  assert.deepEqual(await leggi(),[]);
  assert.equal(Object.keys(base.testi).length,6);
});
