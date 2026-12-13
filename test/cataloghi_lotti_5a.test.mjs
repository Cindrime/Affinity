import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import * as cataloghi from '../eco/cataloghi_lotti_5a.js';
import {controlla} from '../eco/controllo_lotti_5a.js';

test('19 cataloghi reali, senza modifiche ai valori di base',()=>{
  assert.equal(Object.keys(cataloghi).length,19);
  for(const [nome,base] of Object.entries(cataloghi)) {
    const dati=JSON.parse(readFileSync(new URL('../eco/'+nome+'.json',import.meta.url)));
    assert.deepEqual(base,dati,nome);
    assert.equal(controlla(nome,dati),dati);
  }
});

test('Versione assente, tipo errato, versione futura e struttura vuota non attivano regole',()=>{
  for(const [nome,base] of Object.entries(cataloghi)) {
    for(const dati of [null,[],{version:1,attivo:true},...['1',2,undefined].map(version=>({...base,version}))]) {
      const avvisi=[];
      const r=controlla(nome,dati,m=>avvisi.push(m));
      assert.equal(r.attivo,false,nome);
      assert.deepEqual(avvisi,[nome+'.json incompatibile, uso i valori di riserva']);
    }
  }
});

test('Rifiuta traduzioni assenti, soglie disordinate, cache e limiti fuori intervallo',()=>{
  const casi={
    traguardi_posta_5a:{soglie:[10,10]},
    cache_pubblica:{secondi:61},
    limite_amici_5a:{massimo:101},
    limite_club_5a:{massimo:0},
    promemoria_daily_5a:{testi:{it:'riservato'}},
    caso_settimana_5a:{lunedi:'2026-12-08'},
    frase_giorno_5a:{frasi:cataloghi.frase_giorno_5a.frasi.slice(1)},
    filtro_nick_5a:{vietate:null}
  };
  for (const [nome,campi] of Object.entries(casi)) {
    const r=controlla(nome,{...cataloghi[nome],...campi},m=>assert.ok(!m.includes('riservato')));
    assert.equal(r.attivo,false,nome);
    assert.notDeepEqual(r,{...cataloghi[nome],...campi});
  }
});
