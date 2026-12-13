import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {aggrega,rapporto,vistaErrori} from '../eco/errori_aggregati_5a.js';

test('Mille invii, due firme, vista senza dati liberi e scadenza',async()=>{
  const a=crea(), st=a.R.ctx.storage, ora=Date.now();
  for(let i=0;i<1000;i++) await aggrega(st,'TypeError: privato','1.2.3+4',String(i%2),ora);
  assert.deepEqual(await rapporto(st,ora),[{tipo:'TypeError',versione:'1.2.3+4',invii:1000,distintiPerGiorno:2}]);
  await a.chiama('/api/errore',{corpo:{messaggio:'privato',versione:'privato',stack:'mail'}});
  const html=await vistaErrori(a.env,a.env.AFFINITY_TOKEN);
  assert.match(html,/1000/);
  assert.match(html,/Altro/);
  assert.doesNotMatch(html,/privato|mail/);
  assert.equal(await vistaErrori(a.env,'errato'),'');
  assert.deepEqual(await rapporto(st,ora+30*86400000),[]);
  assert.equal((await st.list({prefix:'errori-aggregati:v1:'})).size,0);
});
