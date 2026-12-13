import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
for(const [oggi,ieri,ora] of [['2026-03-29','2026-03-28',18],['2026-10-25','2026-10-24',19]]) {
  test('Cambio ora '+oggi+' e doppia richiesta',async()=>{
    const a=crea(), st=a.U.ctx.storage;
    a.orologio.ora=Date.parse(oggi+'T'+ora+':00Z')-1;
    const {token,id}=await a.giocatore('Serie');
    const salva=(serie,giorniDaily={})=>st.put('d:'+id,{dati:{nativa:{ultimaDaily:ieri,serie,giorniDaily}}});
    const leggi=async()=> (await a.chiama('/api/acc/regali',{token})).j.regali;
    await salva(4);
    assert.deepEqual(await leggi(),[]);
    a.orologio.ora++;
    await salva(0);
    assert.deepEqual(await leggi(),[]);
    await salva(4,{[oggi]:true});
    assert.deepEqual(await leggi(),[]);
    await salva(4);
    await Promise.all([leggi(),leggi()]);
    assert.deepEqual((await leggi()).map(m=>m.id),['serie-'+oggi]);
    await st.delete('r:'+id);
    assert.deepEqual(await leggi(),[]);
  });
}
