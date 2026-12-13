import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {allarme,contaErrore} from '../eco/allarme_errori_5a.js';
import base from '../eco/allarme_errori_5a.json' with {type:'json'};
import {INTERRUTTORI} from '../eco/interruttori.js';
import worker from '../eco/worker_avventure.js';

test('allarme solo sopra la soglia, senza errori vecchi né messaggi privati',async()=>{
  const a=crea(), st=a.R.ctx.storage, ora=Date.now();
  const v=INTERRUTTORI.find(x=>x.id==='allarme-errori');
  const pagina=async()=> (await worker.fetch(new Request('https://affinity.test/api/admin?k='+a.env.AFFINITY_TOKEN),a.env,{})).text();
  await contaErrore(st,ora);
  assert.equal(await st.get('ultimi-errori:v1'),undefined);
  await st.put(v.chiave,{[v.campo]:true});
  for(let i=1;i<base.soglia;i++) await contaErrore(st,ora);
  assert.equal(await allarme(st,ora),false);
  await contaErrore(st,ora);
  assert.equal(await allarme(st,ora),false);
  await a.R.fetch(new Request('https://x/api/errore',{method:'POST',body:JSON.stringify({messaggio:'privato-abc'})}));
  const html=await pagina();
  assert.match(html,/errori dell’app nell’ultima ora/);
  assert.doesNotMatch(html,/privato-abc/);
  assert.equal(await allarme(st,ora+3600000),false);
  await st.put(v.chiave,{[v.campo]:false});
  assert.doesNotMatch(await pagina(),/errori dell’app nell’ultima ora/);
});
