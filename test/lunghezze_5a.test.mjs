import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {controllaLunghezze} from '../eco/lunghezze.js';
import schema from '../eco/lunghezze.json' with {type:'json'};

test('limite meno uno, esatto e superato per tutti i campi',()=>{
  for(const [rotta,limiti] of Object.entries(schema.rotte)){
    for(const [campo,n] of Object.entries(limiti)){
      const prova=v=>controllaLunghezze(rotta,{[campo]:v});
      assert.equal(prova('a'.repeat(n-1)),null);
      assert.equal(prova('a'.repeat(n)),null);
      // un'emoji conta 1, come nel campo di testo dell'app
      assert.equal(prova('a'.repeat(n-1)+'🌙'),null);
      assert.deepEqual(prova('a'.repeat(n)+'🌙'),{errore:'testo_troppo_lungo',campo,massimo:n});
      assert.equal(prova(['a']).errore,'testo_non_valido');
    }
  }
});
test('un messaggio troppo lungo non spende monete e un parere non viene salvato',async()=>{
  const a=crea(), {token}=await a.giocatore('Viola');
  for(const [p,limiti] of Object.entries(schema.rotte)){
    for(const [campo,n] of Object.entries(limiti)){
      const r=await a.chiama('/api/acc/'+p,{token,corpo:{[campo]:'a'.repeat(n+1)},
        intestazioni:p==='admin-regalo'?{'x-admin':a.env.AFFINITY_TOKEN}:{}});
      assert.equal(r.status,400,p);
      assert.equal(r.j.campo,campo,p);
    }
  }
  for(const prefix of ['par:','rgm:','bug:']) assert.equal((await a.U.ctx.storage.list({prefix})).size,0);
});
