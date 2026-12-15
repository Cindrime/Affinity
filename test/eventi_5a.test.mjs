import test from "node:test";
import assert from "node:assert/strict";
import worker from "../eco/worker_avventure.js";
import {crea} from "./ambiente.mjs";
import {aggiorna} from "../eco/eventi_5a.js";
const esempio={azione:"crea",id:"festa",dal:"2026-12-31",al:"2027-01-01",tema:"natale",modalita:"Daily",premio:"1",it:"Festa",en:"Party",es:"Fiesta",fr:"Fête",de:"Fest","pt-BR":"Festa"};
test("validazione calendario",()=>{
  for(const diff of [{it:" "},{de:"<a>"},{dal:"2026-02-29"},{al:"2025-01-01"},{tema:"?"},{modalita:"?"},{premio:601},{premio:0},{id:"?"}]){
    assert.equal(aggiorna({eventi:[]},new URLSearchParams({...esempio,...diff})),null);
  }
});
test("descrizioni facoltative indipendenti per lingua",()=>{
  const creaEvento=diff=>aggiorna({eventi:[]},new URLSearchParams({...esempio,...diff}));
  assert.equal(creaEvento({}).eventi[0].descrizione,undefined);
  for (const valore of ["<b>", "a".repeat(501), "x\ny"])
    assert.equal(creaEvento({"descrizione-it":valore}),null);
  const testo="x".repeat(500);
  assert.deepEqual(creaEvento({"descrizione-es":testo,"descrizione-de":"  "}).eventi[0].descrizione,{es:testo});
});
test("admin, anteprima, attivazione separata e confini italiani",async()=>{
  const a=crea(),origin="https://affinity.test",url=origin+"/api/admin/eventi?k="+a.env.AFFINITY_TOKEN;
  const invia=(obj,o=origin)=>worker.fetch(new Request(url,{method:"POST",headers:{origin:o},body:new URLSearchParams(obj)}),a.env,{});
  const lista=async()=> (await a.chiama("/api/eventi")).j.eventi;
  assert.equal((await a.chiama("/api/admin/eventi")).status,403);
  assert.equal((await invia(esempio,"https://other.test")).status,403);
  assert.equal((await invia({...esempio,"descrizione-pt-BR":"  abc  "})).status,303);
  assert.equal((await invia(esempio)).status,400);
  a.orologio.ora=Date.parse("2026-12-30T23:00Z");
  await invia({azione:"stato",id:"festa",attivo:"1"});
  assert.deepEqual(await lista(),[]);
  await invia({azione:"calendario",attivo:"1"});
  assert.equal((await lista())[0].nome.fr,"Fête");
  assert.deepEqual((await lista())[0].descrizione,{"pt-BR":"abc"});
  const html=await (await worker.fetch(new Request(url),a.env,{})).text();
  assert.match(html,/Cosa vedrà.*Festa/);
  for (const l of ["it","en","es","fr","de","pt-BR"])
    assert.ok(html.includes(`name="descrizione-${l}"`));
  a.orologio.ora=Date.parse("2027-01-01T23:00Z");
  assert.deepEqual(await lista(),[]);
});
