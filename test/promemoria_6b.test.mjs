import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const leggi=p=>readFileSync(new URL('../apps/gioco/'+p,import.meta.url),'utf8');
const src=leggi('lib/servizi/notifiche.dart');

test('Promemoria · Daily nel fuso del telefono (#244), torneo serale alle 20:50 di Roma',()=>{
  // Prima il promemoria Daily era sempre alle 19 di Roma (alle 3 di notte a Tokyo): ora segue il fuso del telefono.
  assert.match(src,/static tz\.TZDateTime prossimoPromemoria\(tz\.Location luogo, int ora/);
  assert.match(src,/final luogo = await _fusoTelefono\(\);/);
  assert.doesNotMatch(src,/tz\.TZDateTime\(tz\.local,/, 'nessun promemoria in tz.local (che è UTC)');
  // il torneo serale resta un orario italiano
  assert.match(src,/tz\.getLocation\('Europe\/Rome'\)/);
  assert.match(src,/ora0.day, 20, 50/);
});

test('Promemoria · tutte le chiavi usate dalle notifiche hanno un testo',()=>{
  const chiavi=[...src.matchAll(/\btr\('((?:\\.|[^'])*)'\)/g)].map(m=>m[1].replaceAll("\\'","'"));
  assert.ok(chiavi.length>=8);
  for(const lingua of ['it','en','es','fr','de','pt']){
    const catalogo=lingua==='it'?null:JSON.parse(leggi('assets/lingue/'+lingua+'.json'));
    for(const k of chiavi){
      const v=catalogo?catalogo[k]:k;
      assert.ok(v?.trim(),lingua+' '+k);
      if(k.includes('Daily')) assert.ok(v.includes('Daily'));
      if(k.includes('10 minuti')) assert.ok(v.includes('10'));
    }
  }
});
