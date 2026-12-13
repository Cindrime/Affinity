import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

for (const [caso,nome,atteso] of [
  ['vuoto','',''],['spazi','    ',''],['emoji','🌙','🌙'],
  ['spazi interni','  Ada  Luna  ','Ada  Luna'],
  // Dal 13/12 (#327, #259) un nome oltre 24 caratteri è rifiutato, non più tagliato.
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
  assert.equal(p.status,nome&&!atteso?400:200);
  if(p.status===200) assert.equal(p.j.profilo.nome,atteso||g.nick);
});
test('Nome · emoji a cavallo del limite',async()=>{
  // Oltre il limite il nome è rifiutato (#327): nessun carattere spezzato a metà.
  const a=crea(), g=await a.giocatore('confine');
  const p=await a.chiama('/api/acc/profilo',{token:g.token,corpo:{nome:'a'.repeat(23)+'🌙'}});
  assert.equal(p.status,400);
  assert.equal(p.j.campo,'nome');
});
