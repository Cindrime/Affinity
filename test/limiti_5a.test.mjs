import test from "node:test";
import assert from "node:assert/strict";
import {creaLimite} from "../eco/limiti_5a.js";
test("budget separati per IP e famiglia, indipendenti dalla query e dagli id",()=>{
  const limite=creaLimite();
  const prova=(p,ip="192.0.2.1",ms=5000)=>limite(new Request("https://example.org"+p,{headers:{"cf-connecting-ip":ip}}),ms);
  for (let i=0;i<60;i++) assert.equal(prova("/daily/scheda/it/"+i+"/1/2"),undefined);
  const r=prova("/daily/scheda/en/altro/0/1?q=x");
  assert.equal(r.status,429);
  assert.equal(r.headers.get("retry-after"),"55");
  for (const p of ["/api/eventi","/e/abc","/api/daily","/api/admin/eventi"]) assert.equal(prova(p),undefined);
  assert.equal(prova("/daily/scheda/a","192.0.2.2"),undefined);
  assert.equal(prova("/daily/scheda/a",undefined,60000),undefined);
});
