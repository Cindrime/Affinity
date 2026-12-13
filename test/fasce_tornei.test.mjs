import test from "node:test";
import assert from "node:assert/strict";
import {crea} from "./ambiente.mjs";
import {calendario,regione} from "../eco/fasce_tornei.js";
import {orariQualificazioni} from "../eco/qualificazioni.js";

test("settimane di cambio ora, fasce e confine domenicale",async()=>{
  const st={get:async()=>({versione:1,attivo:true})};
  for(const [data,utc] of [["2026-03-02",1],["2026-10-26",2]]){
    const ora=Date.parse(data+"T12:00Z");
    const f=await calendario(st,ora,"America/New_York");
    assert.equal(new Date(f.at(-1).inizio).getUTCHours(),utc);
    assert.deepEqual(await calendario(st,ora,"America/Errore"),orariQualificazioni(ora));
    assert.equal((await calendario(st,Date.parse(f.at(-1).inizio)-1,"America/New_York")).length,1);
    assert.equal((await calendario(st,Date.parse(f.at(-1).inizio),"America/New_York")).length,0);
  }
  assert.equal(regione("America/Los_Angeles"),"ovest");
  assert.equal(regione("America/Sao_Paulo"),"sud");
  assert.equal(regione(null),"roma");
});

test("solo admin abilita, stessa fascia per lista e iscrizione, quota unica",async()=>{
  const a=crea(), st=a.U.ctx.storage;
  a.orologio.ora=Date.parse("2026-12-07T12:00Z");
  const {token}=await a.giocatore("luce",{monete:500});
  await st.put("cfg:eco",{scritture:true});
  await a.riservaTornei(15);
  const admin="/api/acc/admin-fasce",intestazioni={"x-admin":a.env.AFFINITY_TOKEN};
  const lista=async()=> (await a.chiama("/api/acc/tornei?fuso=America/New_York",{token})).j.circuito_annuale.qualifica.fasce;
  assert.equal((await a.chiama(admin,{token,corpo:{attivo:true}})).status,403);
  assert.equal((await a.chiama(admin,{intestazioni,corpo:{attivo:1}})).status,400);
  const base=await lista();
  assert.deepEqual(base.map(x=>x.inizio),orariQualificazioni(a.orologio.ora).map(x=>x.inizio));
  assert.equal((await a.chiama(admin,{intestazioni,corpo:{attivo:true}})).status,200);
  const [f]=await lista();
  assert.equal(f.inizio,"2026-12-10T02:00:00.000Z");
  const entra=fuso=>a.chiama("/api/acc/qualificazione-iscriviti",{token,corpo:{fuso,fascia:f.fascia,quota:100}});
  assert.equal((await entra("Europe/Rome")).status,409);
  const r=await entra("America/New_York");
  assert.equal(r.status,200,JSON.stringify(r.j));
  assert.equal((await entra("America/New_York")).j.id,r.j.id);
  assert.equal((await lista())[0].tabelloni.length,1);
  await a.chiama(admin,{intestazioni,corpo:{attivo:false}});
  assert.equal((await lista())[0].fascia,base[0].fascia);
});
