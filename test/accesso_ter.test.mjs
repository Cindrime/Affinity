import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
const vie=['fasce','interruttori','programmati','push','motivi-segnalazioni','giocatori-lingua','problemi','backup-pagina','registro-backup','coerenza-monete','elenco','pubblicita','pagamenti','economia','pareri','eta','regalo','ruolo','blocca','prova','email-conferma'];
test('Le venti operazioni amministrative rifiutano ospite e giocatore',async()=>{
  const a=crea(),g=await a.giocatore('normale');
  for(const via of vie) for(const token of [undefined,g.token]){
    const r=await a.chiama('/api/acc/admin-'+via,{token,corpo:{}});
    assert.ok([401,403].includes(r.status),via+' '+r.status);
  }
});
