import test from "node:test";
import assert from "node:assert/strict";
import {rispostaSicura} from "../eco/errori_5a.js";
test("sei lingue, nessun errore interno e rispetto dei codici",async()=>{
  for(const status of [400,401,403,404,409,429,500,502]){
    const testi=new Set();
    for(const l of ["it","en","es","fr","de","pt-BR"]){
      const req=new Request("https://example.org/api/eventi",{headers:{"accept-language":l}});
      const r=await rispostaSicura(req,()=>Response.json({errore:"segreto",stack:"segreto"},{status,headers:{"retry-after":"10"}}));
      assert.equal(r.status,status);
      assert.equal(r.headers.get("retry-after"),"10");
      const j=await r.json();
      assert.ok(!JSON.stringify(j).includes("segreto"));
      testi.add(j.errore);
    }
    assert.equal(testi.size,6);
  }
  const req=new Request("https://example.org/api/daily");
  assert.equal((await rispostaSicura(req,()=>{throw Error("interno")})).status,500);
  const ok=Response.json({ok:true});
  assert.equal(await rispostaSicura(req,()=>ok),ok);
});
