import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { gunzipSync } from 'node:zlib';
import { Utenti } from '../eco/worker_avventure.js';
import { crea } from './ambiente.mjs';
import { parteMira, valoreMira } from '../eco/affinita_mira.js';
const id = 'gen-0081176623181d6a7881';
const version = 'r9-ed-8079056ea689-hh8-v1';
const read = path => readFileSync(new URL('..'+path,import.meta.url));
test('Diagnostica IT, dizionario e assenza da entrambe le tabelle',()=>{
  const table = (path,key) => JSON.parse(gunzipSync(read('/data/affinita/'+path+'/it/p'+parteMira(key)+'.json.gz')))[key];
  const a = table('mira-srv',id), b = table('stima','candela');
  assert.ok(a && b);
  const src = read('/apps/gioco/lib/servizi/r8_locale.dart').toString();
  const words = [...src.split('const parole = [')[1].split('];')[0].matchAll(/'([a-z]+)'/g)];
  assert.equal(words.length,10);
  const voc = new Set(read('/apps/gioco/assets/dati/vocabolario.txt').toString().split(/\r?\n/));
  for(const [,w] of words){
    assert.ok(voc.has(w) && w!=='candela');
    for(const t of [a,b]) assert.equal(valoreMira(t,w),undefined);
  }
});
test('Cache Solo autenticata, concorrente, condivisa tra account Solo, precedenza tabelle',async()=>{
  const a=crea(), u=await a.giocatore('r8uno'), z=await a.giocatore('r8due');
  const post=(b={},token=u.token)=>a.chiama('/api/acc/r8-solo',{token,corpo:{
    enigma:id,versione:version,locale:'it',parola:'pianoforte',...b}});
  assert.equal((await post()).status,404);
  assert.equal((await a.chiama('/api/affinita/disponibilita')).j.cacheSolo,undefined);
  a.env.R8_CACHE_INTERNA=version;
  assert.equal((await a.chiama('/api/affinita/disponibilita')).j.cacheSolo,version);
  a.env.ASSETS={fetch:async req=>{
    const p=new URL(req.url).pathname;
    if(p.endsWith('vocabolario.txt'))return new Response(read(p));
    if(p.endsWith('testa.json'))return Response.json({lingua:p.split('/').at(-2),formato:1,versione:'test',parti:128,scala:1});
    return Response.json(p.includes('mira-srv')?{[id]:'\nfuoco\t8100'}:{});
  }};
  assert.notEqual((await post({},'invalido')).status,200);
  const r=await Promise.all([12,34,56].map(centesimi=>post({centesimi})));
  assert.equal(r[0].status,200);
  assert.equal(new Set(r.map(x=>x.j.centesimi)).size,1);
  assert.equal((await post()).j.centesimi,r[0].j.centesimi);
  // Istanza nuova, storage precedente.
  const nuovo = new Utenti({storage:a.U.ctx.storage},a.env);
  nuovo.adesso = () => a.orologio.ora;
  a.env.UTENTI.get = () => ({fetch:req => nuovo.fetch(req)});
  assert.equal((await post({},z.token)).j.centesimi,r[0].j.centesimi);
  assert.equal((await post({parola:'fuoco',centesimi:0})).j.centesimi,8100);
  for(const b of [{parola:'candela'},{parola:'zzqxzyyz'},{centesimi:-1},{centesimi:10000},{centesimi:1.1},{versione:'r9'},{versione:'r9-ed-8079056ea689-v1'}])
    assert.equal((await post(b)).status,400);
  for(const [locale,parola] of [['en','fire'],['es','fuego'],['pt-BR','fogo'],['de','feuer'],['fr','feu']])
    assert.equal((await post({locale,parola,centesimi:42})).j.centesimi,42);
});
test('Prima partita Solo IT · due tentativi reali fuori dalle tabelle',()=>{
  const catalogo = JSON.parse(read('/apps/gioco/assets/dati/enigmi.json'));
  const id = catalogo.percorsi.solo[0];
  const e = catalogo.enigmi.find(x => x.id === id);
  const sol = JSON.parse(read('/data/affinita/stima/catalogo.json'))[id].it;
  const leggi = (tipo,k) => JSON.parse(gunzipSync(read('/data/affinita/'+tipo+'/it/p'+parteMira(k)+'.json.gz')))[k];
  const mira = leggi('mira-srv',id), stima = leggi('stima',sol);
  assert.ok(mira && stima);
  const voc = new Set(read('/apps/gioco/assets/dati/vocabolario.txt').toString().split(/\r?\n/));
  for(const w of ['pianoforte','marciapiede']){
    assert.ok(voc.has(w) && ![sol,...e.forme].includes(w));
    assert.equal(valoreMira(mira,w),undefined);
    assert.equal(valoreMira(stima,w),undefined);
  }
});
test('Versione selettiva distinta da 2519 e identica su client, bridge e Worker',()=>{
  assert.match(version,/-hh8-v1$/);
  for(const file of ['apps/gioco/lib/servizi/r8_locale.dart',
      'apps/gioco/r8/ios/Classes/AllusiveR8Plugin.mm','eco/r8_locale.js','eco/worker_avventure.js'])
    assert.ok(read('/'+file).toString().includes(version),file);
});
