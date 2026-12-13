import test from 'node:test';
import assert from 'node:assert/strict';
import { crea } from './ambiente.mjs';

for (const ruolo of ['ospite','giocatore']) {
  test('Pannello · nessun dato riservato per '+ruolo, async () => {
    const a=crea();
    const admin=await a.giocatore('caporiservato',{admin:true});
    const token=ruolo==='ospite' ? undefined : (await a.giocatore('visitatore')).token;
    for (const azione of ['numerini','imbuto','registro','segnalazioni','pareri','avventura-anteprima',
                          'regalo','avventura-importa','avventura-enigma-modifica']) {
      const scrive=['regalo','avventura-importa','avventura-enigma-modifica'].includes(azione);
      const opzioni=scrive ? {token,corpo:{nick:'caporiservato',monete:1}} : {token};
      const r=await a.chiama('/api/gestione/'+azione,opzioni);
      assert.equal(r.status,403,azione);
      assert.deepEqual(r.j,{errore:'Solo per gli admin.'},azione);
    }
    const registro=await a.chiama('/api/gestione/registro',{token:admin.token});
    assert.equal(registro.status,200);
    assert.ok(!JSON.stringify(registro.j).includes('visitatore'));
  });
}
