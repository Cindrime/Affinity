import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {unisciTraguardi} from '../eco/progressi_uniti.js';

test('Due telefoni salvano insieme, un terzo riapre e il saldo del server rimane unico', async()=>{
  const a=crea();
  const g=await a.giocatore('sfera',{monete:180,saldoServer:true});
  const altro=await a.giocatore('onda',{monete:50});
  const salva=(nativa, token=g.token)=>a.chiama('/api/acc/salva',{token,
    intestazioni:{'x-economia':'2'},corpo:{unisciProgressi:true,dati:{nativa}}});
  const leggi=async token=>(await a.chiama('/api/acc/io',{token})).j.salvataggio.dati.nativa;
  const dispositivi=[
    {punti:900,partite:35,monete:800,risolti:['m','a'],stelle:{a:{p:'alga'},m:{p:'mare',q:'2026-11-02'}},
      avventura:{m:2,a:3},recordMini:{catena:54},giorniDaily:{'2026-11-01':2},ultimaDaily:'2026-11-01',serie:2},
    {punti:700,partite:34,monete:900,risolti:['m','s'],stelle:{s:{p:'sole'},m:{p:'mare',q:'2026-11-01'}},
      avventura:{m:3},recordMini:{catena:42,svela:15},giorniDaily:{'2026-11-02':3},ultimaDaily:'2026-11-02',serie:3}
  ];
  const risposte=await Promise.all(dispositivi.map(d=>salva(d)));
  assert.deepEqual(risposte.map(r=>r.status),[200,200]);
  for(let i=0;i<3;i++) {
    await salva(dispositivi[i%2]);
    const n=await leggi(g.token);
    assert.deepEqual(n.risolti.sort(),['a','m','s']);
    assert.equal(n.punti,900);
    assert.equal(n.partite,35);
    assert.equal(n.monete,180);
    assert.deepEqual(n.recordMini,{catena:54,svela:15});
    assert.deepEqual(n.avventura,{m:3,a:3});
    assert.equal(n.stelle.m.q,'2026-11-01');
    assert.equal(n.stelle.s.p,'sole');
    assert.equal(n.ultimaDaily,'2026-11-02');
    assert.equal(n.serie,3);
  }
  assert.equal((await leggi(altro.token)).risolti,undefined);
});

test('Il salvataggio unito fuori misura non cancella la copia precedente',async()=>{
  const a=crea();
  const g=await a.giocatore('aurora');
  const salva=nativa=>a.chiama('/api/acc/salva',{token:g.token,corpo:{unisciProgressi:true,dati:{nativa}}});
  assert.equal((await salva({risolti:Array.from({length:400},(_,i)=>'stella'+i)})).status,200);
  assert.equal((await salva({risolti:[],testo:'a'.repeat(1499000)})).status,413);
  const r=await a.chiama('/api/acc/io',{token:g.token});
  assert.equal(r.j.salvataggio.dati.nativa.risolti.length,400);
});

test('Cento aggiornamenti in ritardo mantengono i record senza sommare le risorse',()=>{
  let n={};
  for(let i=0;i<100;i++){
    const nuovo={risolti:[String(i%12)],partite:100-i,recordMini:{svela:i%15},
      monete:10,gettoni:2,scudi:1,offerte:[],avventura:{a:i%3+1}};
    unisciTraguardi(nuovo,n);
    n=nuovo;
  }
  assert.equal(n.risolti.length,12);
  assert.deepEqual([n.partite,n.recordMini.svela,n.avventura.a],[100,14,3]);
  assert.deepEqual([n.monete,n.gettoni,n.scudi],[10,2,1]);
});

test('Una copia tardiva non può dare per salvato un regalo assente dai progressi attivi',async()=>{
  const a=crea(),g=await a.giocatore('regali');
  const salva=(aggiornato,regaliRitirati)=>a.chiama('/api/acc/salva',{token:g.token,
    corpo:{unisciProgressi:true,dati:{nativa:{aggiornato,regaliRitirati}}}});
  await salva(100,['A','B']);
  assert.equal((await salva(75,['C'])).j.superato,true);
  await salva(130,['B','D']);
  const attivo=(await a.chiama('/api/acc/io',{token:g.token})).j.salvataggio.dati.nativa;
  assert.deepEqual(attivo.regaliRitirati,['A','B','D']);
});

test('Daily arretrato sulla stessa data, una nuova serie su una data successiva',()=>{
  const otto={ultimaDaily:'2026-12-20',serie:8,giorniDaily:{'2026-12-20':8}};
  const due={ultimaDaily:'2026-12-20',serie:2,giorniDaily:{'2026-12-20':2}};
  unisciTraguardi(due,otto);
  assert.equal(due.serie,8);
  assert.equal(due.giorniDaily[due.ultimaDaily],8);
  unisciTraguardi(due,{ultimaDaily:'2026-12-24',serie:1});
  assert.equal(due.serie,1);
});
