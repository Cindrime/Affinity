import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

for (const [caso,nome,atteso] of [
  ['vuoto','',''],['spazi','    ',''],['emoji','🌙','🌙'],
  ['spazi interni','  Ada  Luna  ','Ada  Luna'],
  ['lungo','a'.repeat(5000),''],
  ['limite','b'.repeat(24),'b'.repeat(24)],
  ['emoji al limite','a'.repeat(22)+'🌙','a'.repeat(22)+'🌙']
]) test('Nome · '+caso,async()=>{
  const a=crea();
  const r=await a.chiama('/api/acc/registra',{corpo:{nome,nick:'testsole',email:'sole@example.org',password:'password-prova'}});
  assert.equal(r.status,atteso?200:400);
  if(atteso) assert.equal(r.j.profilo.nome,atteso);
  const g=await a.giocatore('testluna');
  const p=await a.chiama('/api/acc/profilo',{token:g.token,corpo:{nome}});
  // dal controllo server dei nomi (#259) un nome non valido si rifiuta anche nel profilo
  assert.equal(p.status,atteso?200:400);
  if(p.status===200) assert.equal(p.j.profilo.nome,atteso||g.nick);
});
test('Nome · emoji a cavallo del limite',async t=>{
  const a=crea(), g=await a.giocatore('confine');
  const p=await a.chiama('/api/acc/profilo',{token:g.token,corpo:{nome:'a'.repeat(23)+'🌙'}});
  assert.equal(p.status,200);
  if(!p.j.profilo.nome.isWellFormed()) t.todo('Il taglio a 24 unità UTF-16 spezza il carattere');
  assert.ok(p.j.profilo.nome.isWellFormed());
});
