import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

test('Versione minima facoltativa, confronto numerico e versioni sconosciute',async()=>{
  const a=crea();
  const leggi=async v=>(await a.chiama('/api/versione-minima?versione='+v)).j;
  assert.equal((await leggi('1.0.0')).aggiorna,false);
  const admin='/api/admin/versione-minima';
  assert.equal((await a.chiama(admin)).status,403);
  const salva=(minima,origin='https://affinity.test')=>a.U.fetch(new Request('https://affinity.test'+admin+'?k='+a.env.AFFINITY_TOKEN,
    {method:'POST',headers:{origin},body:new URLSearchParams({minima,attivo:'on'})}));
  assert.equal((await salva('1.x')).status,400);
  assert.equal((await salva('1.10.2','https://altro.test')).status,403);
  assert.equal((await salva('1.10.2')).status,303);
  for(const v of ['1.10.2','1.10.3','2.0.0','ignota','','1.10','1.2.3-beta']) assert.equal((await leggi(v)).aggiorna,false,v);
  for(const v of ['1.9.99','1.10.1','0.99.0']){
    const x=await leggi(v);
    assert.equal(x.minima,'1.10.2');
    assert.equal(x.aggiorna,true);
    assert.deepEqual(Object.keys(x.testi).sort(),['de','en','es','fr','it','pt-BR']);
  }
});

test('Obbligo esplicito, revocabile e limitato alle versioni note inferiori',async()=>{
  const a=crea();
  const url='https://affinity.test/api/admin/versione-minima?k='+a.env.AFFINITY_TOKEN;
  const leggi=async v=>(await a.chiama('/api/versione-minima?versione='+v)).j.obbligatoria;
  assert.equal(await leggi('1.0.0'),false);
  for(const flag of [true,false]){
    const body=new URLSearchParams({minima:'2.0.0',attivo:'on'});
    if(flag) body.set('obbligatoria','on');
    const risposta=await a.U.fetch(new Request(url,{method:'POST',headers:{origin:new URL(url).origin},body}));
    assert.equal(risposta.status,303);
    assert.equal(await leggi('1.0.0'),flag);
    for(const v of ['2.0.0','3.0.0','ignota']) assert.equal(await leggi(v),false);
    const pagina=await a.U.fetch(new Request(url));
    assert.equal(/name=obbligatoria checked/.test(await pagina.text()),flag);
  }
});
