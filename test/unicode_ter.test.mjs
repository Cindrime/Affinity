import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
test('Nomi con accenti, caratteri invisibili, righe, apici e simboli',async()=>{
  const a=crea(),g=await a.giocatore('prove');
  for(const [nome,atteso] of [['Éva 🌙','Éva 🌙'],['Lu\u200Bca','Lu\u200Bca'],['Ma\nria','Maria'],["D'Angelo","D'Angelo"],['<Ada> & Lia','Ada & Lia']]){
    const r=await a.chiama('/api/acc/profilo',{token:g.token,corpo:{nome}});
    assert.equal(r.status,200);
    assert.equal(r.j.profilo.nome,atteso);
  }
});
