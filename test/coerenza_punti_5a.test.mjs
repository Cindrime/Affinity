import {test} from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';

function differenze(partite,classifica) {
  const previsti=new Map();
  for(const {nick,punti} of partite) previsti.set(nick,(previsti.get(nick)??0)+punti);
  const effettivi=new Map(classifica.map(x=>[x.nick,x.valore]));
  const errori=[];
  for(const nick of new Set([...previsti.keys(),...effettivi.keys()])){
    const attesi=previsti.get(nick)??0, trovati=effettivi.get(nick)??0;
    if(attesi!==trovati) errori.push({nick,attesi,trovati,scarto:trovati-attesi});
  }
  return errori;
}

test('Punti registrati, doppio invio e differenza voluta nella sola settimana',async t=>{
  t.mock.timers.enable({apis:['Date'],now:Date.parse('2026-12-13T12:00Z')});
  const a=crea(), luna=await a.giocatore('luna'), sole=await a.giocatore('sole');
  const partite=[];
  async function gioca({token,nick},corpo,punti){
    const r=await a.chiama('/api/acc/lega-partita',{token,corpo});
    assert.equal(r.status,200);
    assert.equal(r.j.contata,punti>0);
    if(r.j.contata) partite.push({nick,punti});
  }
  const daily={modo:'daily',parola:'mare',risolta:true,indizi:2,secondi:15};
  await gioca(luna,daily,70);
  await gioca(luna,daily,0);
  await gioca(luna,{risolta:false,indizi:5,secondi:30},2);
  await gioca(sole,{...daily,modo:'solo'},50);
  async function verifica(tipo){
    const r=await a.chiama('/api/acc/classifica',{token:luna.token,corpo:{tipo}});
    assert.equal(r.status,200);
    return differenze(partite,r.j.classifica);
  }
  for(const tipo of ['settimana','mese']) assert.deepEqual(await verifica(tipo),[]);
  await a.U.ctx.storage.put('pw:2026-50:'+luna.id,79);
  t.mock.timers.tick(61000);
  assert.deepEqual(await verifica('settimana'),[{nick:'luna',attesi:72,trovati:79,scarto:7}]);
  assert.deepEqual(await verifica('mese'),[]);
});
