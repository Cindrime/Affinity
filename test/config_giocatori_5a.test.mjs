import test from 'node:test';
import assert from 'node:assert/strict';
import saluto from '../eco/bentornato.json' with {type:'json'};
import orario from '../eco/silenzio.json' with {type:'json'};

test('File futuri: niente saluto o modifiche, resta la fascia già attivata',async t=>{
  for(const d of [saluto,orario]){
    assert.equal(d.version,1);
    d.version=2;
    t.after(()=>{d.version=1;});
  }
  const {perId}=await import('../eco/interruttori.js');
  const {alRientro,gestisciRientro}=await import('../eco/bentornato.js');
  const {filtraOrario,pannelloSilenzio}=await import('../eco/silenzio.js');
  const st={get:()=>assert.fail('lettura inattesa'),put:()=>assert.fail('scrittura inattesa')};
  assert.deepEqual(await alRientro(st,'id','it',0),{});
  for(const [id,fn] of [['bentornato',gestisciRientro],['silenzio-notturno',pannelloSilenzio]]){
    assert.equal(perId.has(id),false);
    assert.equal((await fn(new Request('https://x/'),st,'k')).status,403);
    for(const method of ['GET','POST'])
      assert.equal((await fn(new Request('https://x/?k=k',{method,headers:{origin:'https://x'}}),st,'k')).status,503);
  }
  const telefoni=[['a',{fuso:'UTC'}],['b',{}]];
  const filtra=(attivo,h)=>filtraOrario({get:()=>({version:1,attivo})},telefoni,Date.UTC(2026,0,1,h));
  assert.deepEqual(await filtra(true,8),[telefoni[0]]);
  assert.deepEqual(await filtra(true,22),[]);
  assert.deepEqual(await filtra(false,22),telefoni);
});

test('Configurazioni v1, soglie, lingue e orari',async()=>{
  const {leggiConfigGiocatori}=await import('../eco/config_giocatori_5a.js');
  for(const [nome,d,errori] of [
    ['bentornato',saluto,[{giorni:0},{giorni:366},{giorni:1.5},{testi:null},{testi:{...saluto.testi,'pt-BR':' '}}]],
    ['silenzio',orario,[{dalle:'8'},{alle:23},{dalle:22}]]
  ]){
    assert.equal(leggiConfigGiocatori(nome,d,assert.fail),d);
    for(const x of [null,{},...[{version:'1'},{attivo:1},...errori].map(e=>({...d,...e}))]){
      const log=[];
      assert.equal(leggiConfigGiocatori(nome,x,m=>log.push(m)),null);
      assert.deepEqual(log,[nome+'.json incompatibile']);
    }
  }
});
