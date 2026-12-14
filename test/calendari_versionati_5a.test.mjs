import test from 'node:test';
import assert from 'node:assert/strict';
import parole from '../eco/parola_settimana.json' with {type:'json'};
import modalita from '../eco/modalita_settimana.json' with {type:'json'};
import enigma from '../eco/enigma_consigliato.json' with {type:'json'};

test('Versione futura: né anteprima né scritture, anche dal pannello',async t=>{
  // Simulazione isolata nel processo di questo file di test, senza modifiche su disco.
  for(const d of [parole,modalita,enigma]){
    assert.equal(d.version,1);
    d.version=2;
    t.after(()=>{d.version=1;});
  }
  const {perId,nelDO}=await import('../eco/interruttori.js');
  const st={get(){assert.fail('lettura inattesa');},put(){assert.fail('scrittura inattesa');}};
  for (const [id,funzione] of [['parola-settimana','parolaSettimana'],['modalita-settimana','modalitaSettimana'],['enigma-consigliato','consiglio']]) {
    const modulo=await import('../eco/'+id.replaceAll('-','_')+'.js');
    const chiedi=(path,method='GET')=>modulo[funzione](new Request('https://x/api/'+path,{method}),st,'token',Date.now());
    const pubblico=await chiedi(id);
    assert.equal(pubblico.status,200);
    assert.deepEqual(await pubblico.json(),{version:1,attivo:false});
    assert.equal((await chiedi(id,'POST')).status,405);
    assert.equal((await chiedi('admin/'+id)).status,403);
    for(const metodo of ['GET','POST']) assert.equal((await chiedi('admin/'+id+'?k=token',metodo)).status,503);
    assert.equal(perId.has(id),false);
    assert.equal((await nelDO(st,'utenti',{method:'POST'},{id,acceso:true})).status,400);
  }
});

test('Controlli di versione, data civile, ciclo, traduzioni e intervallo',async()=>{
  const {leggiCalendario}=await import('../eco/calendari_versionati_5a.js');
  function rifiuta(nome,d) {
    const log=[];
    assert.equal(leggiCalendario(nome,d,(...args)=>log.push(args)),null);
    assert.deepEqual(log,[[nome+'.json incompatibile']]);
  }
  for(const [nome,d] of Object.entries({parola_settimana:parole,modalita_settimana:modalita,enigma_consigliato:enigma})){
    assert.equal(leggiCalendario(nome,d,assert.fail),d);
    for(const x of [null,{},...['1',undefined,2].map(version=>({...d,version})),{...d,attivo:1}]) rifiuta(nome,x);
    if(d===enigma) continue;
    for(const inizio of ['2026-02-30','2026-12-08','2026-13-20',null]) rifiuta(nome,{...d,inizio});
    for(const settimane of [[],null,[null],[{...d.settimane[0],fr:' '}]]) rifiuta(nome,{...d,settimane});
  }
  rifiuta('modalita_settimana',{...modalita,settimane:parole.settimane});
  for(const giorniSenzaRipetizioni of [-1,1.5,'30',null]) rifiuta('enigma_consigliato',{...enigma,giorniSenzaRipetizioni});
});
