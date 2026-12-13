import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
test('Nomi con accenti, caratteri invisibili, righe, apici e simboli',async()=>{
  const a=crea(),g=await a.giocatore('prove');
  // Dal 13/12 (#259) caratteri invisibili, a capo e < > sono rifiutati invece che ripuliti.
  for(const [nome,atteso] of [['Éva 🌙','Éva 🌙'],['Lu\u200Bca',null],['Ma\nria',null],["D'Angelo","D'Angelo"],['<Ada> & Lia',null]]){
    const r=await a.chiama('/api/acc/profilo',{token:g.token,corpo:{nome}});
    assert.equal(r.status,atteso===null?400:200,JSON.stringify(nome));
    if(atteso!==null) assert.equal(r.j.profilo.nome,atteso);
  }
});
