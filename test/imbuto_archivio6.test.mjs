import test from 'node:test';
import assert from 'node:assert/strict';
import {storage,crea} from './ambiente.mjs';
import {contaEventi,riepilogo} from '../eco/imbuto.js';
import worker from '../eco/worker_avventure.js';

test('mezzanotte di Roma, passi saltati e doppi, ritorni D1 e D7',async()=>{
  const st=storage(), ora=Date.parse('2026-03-07T12:00Z');
  const evento=(quando,tipo='avvio',risolta=false,dispositivo='telefono')=>({tipo,quando,risolta,dispositivo});
  const eventi=[evento('2026-02-28T22:59:59Z'),evento('2026-02-28T23:00:00Z','partita'),
    evento('2026-03-01T10:00Z','partita',true),evento('2026-03-07T10:00Z'),
    evento('2026-03-01T09:00Z','partita',true,'web-senza-avvio')];
  for(let i=0;i<2;i++) await contaEventi(st,eventi,ora);
  const d=await riepilogo(st,10,ora);
  assert.deepEqual(d.totale,{inst:2,gioc:2,trov:2,g2:1,g7:1,web:1});
  assert.equal(d.righe.find(r=>r.giorno==='2026-02-28').g2,1);
});
test('link pubblici storici, ospite, lingua e parametri ignorati',async()=>{
  const a=crea();
  for(const fine of ['','?scade=1','?giocato=1']){
    const r=await worker.fetch(new Request('https://cindrime.eu/e/prova'+fine,{headers:{'accept-language':'fr-FR'}}),a.env,{waitUntil(){}});
    assert.equal(r.status,200);
    const html=await r.text();
    assert.match(html,/lang="fr"/);
    assert.match(html,/affinity:\/\/enigma\/prova"/);
  }
  const r=await worker.fetch(new Request('https://cindrime.eu/e/a%3C%22b'),a.env,{waitUntil(){}});
  assert.match(await r.text(),/affinity:\/\/enigma\/ab"/);
});
// Prova sul manifesto tolta: scritta per la copia #246, main ha un controllo più severo (manifesto_archivio_5a.js).

