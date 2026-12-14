import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {crea, storage} from './ambiente.mjs';
import {Aspetto} from '../eco/aspetto.js';
import {SEZIONI, INTERRUTTORI} from '../eco/interruttori.js';
import worker from '../eco/worker_avventure.js';

const guida = readFileSync(new URL('../docs/ADMIN/INTERRUTTORI_5A.md',import.meta.url),'utf8');
const link = [...guida.matchAll(/\((https:\/\/cindrime\.eu\/api\/admin\?interruttori=[^)]+)\)/g)].map(m=>new URL(m[1]));
const aspetto = new Aspetto({storage:storage()},{});
const {env} = crea({ASPETTO:{idFromName:()=>1,get:()=>aspetto}});
const apri = (url,method='GET') => worker.fetch(new Request(url,{method}),env,{waitUntil(){}});
const autenticato = url => url+'&k='+encodeURIComponent(env.AFFINITY_TOKEN);

test('la guida porta a tutte le sezioni e non contiene chiavi',()=>{
  assert.deepEqual(link.map(u=>u.searchParams.get('interruttori')),SEZIONI.map(s=>s.id));
  assert.ok(link.every(u=>u.searchParams.size===1));
});

for(const url of link) test('sola lettura protetta '+url.search,async()=>{
  assert.equal((await apri(url)).status,403);
  assert.equal((await apri(url+'&k=errata')).status,403);
  assert.equal((await apri(autenticato(url),'POST')).status,405);
  const r = await apri(autenticato(url));
  assert.equal(r.status,200);
  assert.match(r.headers.get('cache-control'),/no-store/);
  const html = await r.text();
  assert.ok(!html.includes(env.AFFINITY_TOKEN));
  assert.doesNotMatch(html,/<form|<script/);
  const id = url.searchParams.get('interruttori');
  const voci = INTERRUTTORI.filter(v=>v.sezione===id);
  assert.deepEqual([...html.matchAll(/<code>([^<]+)<\/code>/g)].map(m=>m[1]),voci.map(v=>v.id));
  assert.equal([...html.matchAll(/<td>(Acceso|Spento|In arrivo)<\/td>/g)].length,voci.length);
});

test('sezione sconosciuta e sorgente non disponibile',async()=>{
  assert.equal((await apri(autenticato('https://cindrime.eu/api/admin?interruttori=altro'))).status,404);
  const guasto = {...env, ASPETTO:{idFromName:()=>1,get:()=>({fetch:async()=>new Response(null,{status:503})})}};
  const r = await worker.fetch(new Request(autenticato(link[0])),guasto,{waitUntil(){}});
  assert.match(await r.text(),/<td>Non disponibile<\/td>/);
});

test('gli stati corrispondono al pannello nativo anche con una modifica salvata', async()=>{
  const a = crea({ASPETTO:env.ASPETTO});
  const admin = await a.giocatore('capo',{admin:true});
  const v = INTERRUTTORI.find(v=>v.id==='sfida-diretta');
  await a.U.ctx.storage.put(v.chiave,{version:1,[v.campo]:!v.predefinito});
  const elenco = await a.chiama('/api/gestione/interruttori',{token:admin.token});
  assert.equal(elenco.status,200);
  assert.equal(elenco.j.voci.find(x=>x.id===v.id).acceso,!v.predefinito);
  for (const url of link) {
    const r = await worker.fetch(new Request(autenticato(url)),a.env,{waitUntil(){}});
    const html = await r.text();
    const attesi = elenco.j.voci.filter(x=>x.sezione===url.searchParams.get('interruttori'))
      .map(x=>x.inArrivo?'In arrivo':x.acceso?'Acceso':'Spento');
    assert.deepEqual([...html.matchAll(/<td>(Acceso|Spento|In arrivo)<\/td>/g)].map(m=>m[1]),attesi);
  }
});
