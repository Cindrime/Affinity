import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('La durata scelta vale al nuovo accesso. Una sessione scaduta resta inutilizzabile',async()=>{
  const a=crea(), g=await a.giocatore('sole');
  const stato=async token=>(await a.chiama('/api/acc/io',{token})).status;
  const durata=giorni=>a.U.fetch(new Request('https://x/api/admin/durata-sessioni?k='+a.env.AFFINITY_TOKEN,
    {method:'POST',headers:{origin:'https://x'},body:new URLSearchParams({giorni})}));
  assert.equal((await durata(31)).status,400);
  assert.equal((await durata(1)).status,303);
  const entra=async()=>(await a.chiama('/api/acc/entra',{corpo:{chi:g.nick,password:'password-lunga'}})).j.token;
  const breve=await entra();
  a.orologio.ora+=86400000-1;
  assert.equal(await stato(breve),200);
  a.orologio.ora++;
  assert.equal(await stato(breve),401);
  assert.equal(await stato(g.token),200);
  const nuovo=await entra();
  assert.notEqual(nuovo,breve);
  assert.equal(await stato(nuovo),200);
  assert.equal(await stato(breve),401);
});
