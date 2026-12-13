import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
// Modello della decisione del 13/12. Non simula la persistenza del telefono.
test('Limite di dieci recuperi per mese, anche a cavallo di Capodanno',()=>{
  const mesi=new Map();
  function recupera(oggi,giorno){
    const mese=oggi.slice(0,7);
    if(!mesi.has(mese)) mesi.set(mese,new Set());
    const fatti=mesi.get(mese);
    if(fatti.size>=10||fatti.has(giorno)||giorno>=oggi) return false;
    fatti.add(giorno);
    return true;
  }
  for(const [oggi,inizio] of [['2026-12-31',1],['2027-01-01',12]]){
    for(let i=inizio;i<inizio+10;i++){
      const data='2026-12-'+String(i).padStart(2,'0');
      assert.equal(recupera(oggi,data),true);
      assert.equal(recupera(oggi,data),false);
    }
    assert.equal(recupera(oggi,'2026-12-30'),false);
  }
  assert.deepEqual([...mesi.values()].map(s=>s.size),[10,10]);
});
