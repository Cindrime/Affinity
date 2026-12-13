import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {statoFascia} from '../eco/stati_fasce.js';

test('messaggi indipendenti dalle fasce regionali, nelle sei lingue',async()=>{
  const a=crea();
  a.orologio.ora=Date.parse('2026-12-07T12:00Z');
  const {token}=await a.giocatore('Viola');
  const lista=async (lingua,fuso)=>(await a.chiama('/api/acc/tornei?lingua='+lingua+'&fuso='+fuso,{token})).j.circuito_annuale.qualifica.fasce;
  const admin=corpo=>a.chiama('/api/acc/admin-fasce',{intestazioni:{'x-admin':a.env.AFFINITY_TOKEN},corpo});
  assert.equal((await lista('it','Europe/Rome'))[0].statoTesto,undefined);
  assert.equal((await admin({messaggi:1})).status,400);
  await admin({attivo:true});
  assert.equal((await admin({messaggi:true})).j.attivo,true);
  for(const [lingua,parola] of Object.entries({it:'Inizia',en:'Starts',es:'Empieza',fr:'Début',de:'Start','pt-BR':'Começa'})){
    for(const fuso of ['Europe/Rome','America/New_York','America/Los_Angeles','America/Sao_Paulo']){
      const [f]=await lista(lingua,fuso);
      assert.ok(f.statoTesto.includes(parola));
      assert.ok(f.statoTesto.includes(String((Date.parse(f.inizio)-a.orologio.ora)/60000)));
    }
  }
  assert.equal((await admin({attivo:false})).j.messaggi,true);
  await admin({messaggi:false});
  assert.equal((await lista('en','Europe/Rome'))[0].statoTesto,undefined);
});
test('ultimo minuto, inizio esatto e giocatore che ha già partecipato',()=>{
  const t='2026-12-07T12:00Z', ora=Date.parse(t);
  assert.match(statoFascia(t,ora-1,'pt'),/1 min$/);
  assert.equal(statoFascia(t,ora,'de'),'Anmeldung geschlossen');
  assert.equal(statoFascia(t,ora-60000,'it',true),'Iscrizioni chiuse');
});
