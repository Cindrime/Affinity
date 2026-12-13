import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const leggi=p=>readFileSync(new URL('../apps/gioco/'+p,import.meta.url),'utf8');
const src=leggi('lib/servizi/notifiche.dart');

test('Promemoria · fuso impostato e orari equivalenti in inverno ed estate',()=>{
  const zona=src.match(/tz.getLocation\('([^']+)'\)/)[1];
  assert.equal(zona,'Europe/Rome');
  assert.match(src,/ora\(p\) \?\? 19/);
  assert.match(src,/ora0.day, 20, 50/);
  const hhmm=(ora,timeZone)=>new Intl.DateTimeFormat('it',{timeZone,hour:'2-digit',minute:'2-digit'}).format(new Date(ora));
  for(const [ora,ny,tokyo] of [['2026-01-10T18:00Z','13:00','03:00'],['2026-07-10T17:00Z','13:00','02:00']]){
    assert.equal(hhmm(ora,zona),'19:00');
    assert.equal(hhmm(ora,'America/New_York'),ny);
    const locale=hhmm(ora,'Asia/Tokyo');
    assert.equal(locale,tokyo);
    assert.ok(parseInt(locale)<6,'il promemoria può cadere di notte');
  }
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
