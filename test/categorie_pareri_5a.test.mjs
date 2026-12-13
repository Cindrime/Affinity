import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {INTERRUTTORI} from '../eco/interruttori.js';

test('pareri compatibili e filtro del pannello, senza cambiare i totali',async()=>{
  const a = crea(), admin = await a.giocatore('capo',{admin:true});
  const voce = INTERRUTTORI.find(v=>v.id==='categorie-pareri');
  const invia = async (testo,categoria) => assert.equal((await a.chiama('/api/acc/parere',{corpo:{testo,categoria}})).status,200);
  const lista = async categoria => (await a.chiama('/api/gestione/pareri',{token:admin.token,corpo:{categoria}})).j;
  assert.equal(voce.predefinito,false);
  await invia('vecchio','idea');
  const prima = await lista('errore');
  assert.ok(!('categorie' in prima) && !('categoria' in prima.pareri[0]));
  await a.U.ctx.storage.put(voce.chiave,{[voce.campo]:true});
  await invia('proposta','idea');
  await invia('mancante');
  await invia('sconosciuta','constructor');
  const r = await lista('idea');
  assert.equal(r.totale,4);
  assert.deepEqual(r.pareri.map(x=>x.testo),['proposta']);
  assert.deepEqual(Object.keys(r.categorie),['idea','errore','enigma','altro']);
  for (const c of Object.values(r.categorie)) assert.deepEqual(Object.keys(c),['it','en','es','fr','de','pt-BR']);
  assert.deepEqual((await lista('altro')).pareri.map(x=>x.testo).sort(),['mancante','sconosciuta','vecchio']);
  assert.equal((await lista()).pareri.length,4);
});
