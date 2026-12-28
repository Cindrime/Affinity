import {test} from 'node:test';
import assert from 'node:assert/strict';
import {posa,scia,apriFiocco} from './movimenti.mjs';

const gesti=['coppa','trofeo','ritratto','grado','fiamma','moneta','orbe','regalo','scudo','stella','ticket','oggetto'];
const reazioni=['saluto','pensa','sorpresa','vittoria','rivincita'];

test('I gesti del busto hanno posture distinte e non alterano la posa finale',()=>{
  const pose=new Set(reazioni.map(r=>JSON.stringify(posa('ritratto',r,.33))));
  assert.equal(pose.size,reazioni.length);
  for(const gesto of gesti){
    const azioni=gesto==='ritratto'?reazioni:['entry','pulse'];
    for(const azione of azioni){
      const p=posa(gesto,azione,1);
      const quota=gesto==='ritratto'?-.105:0;
      for(const scarto of [p.x,p.y,p.z,p.quota-quota,p.scala-1]){
        assert.ok(Math.abs(scarto)<1e-8,gesto);
      }
    }
  }
});

test('Il centro degli orbi è fermo durante ogni tentativo',()=>{
  for(const azione of ['entry','pulse']){
    for(let i=0;i<=100;i++){
      const p=posa('orbe',azione,i/100);
      assert.equal(p.scala,1);
      assert.equal(p.quota,0);
    }
  }
});

test('Scie contenute, finite e più alte per le serie lunghe',()=>{
  const punti=new Float32Array(26*3);
  for(const gesto of ['coppa','trofeo','scudo','fiamma','grado','scrigno','regalo','stella']){
    for(let i=0;i<=100;i++){
      scia(punti,gesto,i/100,1);
      assert.ok(punti.every(n=>Math.abs(n)<1.13),gesto);
    }
  }
  scia(punti,'fiamma',.65,.2);
  const inizio=punti[1];
  scia(punti,'fiamma',.65,.99);
  assert.ok(punti[1]>inizio);
});

test('Il coperchio si solleva prima di inclinarsi e resta aperto a riposo',()=>{
  assert.equal(apriFiocco(0).altezza,0);
  assert.ok(apriFiocco(.25).altezza>.1);
  assert.equal(apriFiocco(.25).inclinazione,0);
  assert.deepEqual(apriFiocco(.95),apriFiocco(1));
  assert.ok(apriFiocco(1).altezza>.30);
});
