import test from "node:test";
import assert from "node:assert/strict";
import {scheda,limite} from "../eco/daily_scheda.js";
import worker from "../eco/worker_avventure.js";
import {crea} from "./ambiente.mjs";
const {env}=crea();
const get=(path,method="GET",ip="192.0.2.1")=>worker.fetch(new Request("https://affinity.test"+path,{method,headers:{"cf-connecting-ip":ip}}),env,{waitUntil(){}});
test("Daily senza spoiler in sei lingue, griglia e anteprima",async()=>{
  for(const [lingua,uno,molti] of [["it","indizio","indizi"],["en","clue","clues"],["es","pista","pistas"],["fr","indice","indices"],["de","Hinweis","Hinweise"],["pt-BR","dica","dicas"]]){
    for(const risolta of [true,false]) for(const indizi of [1,2,3,4,5]){
      const s=scheda({lingua,id:"a".repeat(80),risolta,indizi,parola:"SEGRETO"});
      assert.ok(s.testo.length<=limite && s.testo.includes("Daily") && !s.testo.includes("SEGRETO"));
      assert.equal([...s.griglia].length,5);
      assert.ok(s.risultato.endsWith(indizi===1?uno:molti));
      const path=new URL(s.url).pathname;
      const html=await (await get(path+"?parola=SEGRETO","GET","192.0.2.2")).text();
      for(const x of ["og:image","og:url","og:description",s.griglia,s.risultato,s.sfida]) assert.ok(html.includes(x),x);
      assert.ok(!html.includes("SEGRETO"));
    }
  }
});
test("link preesistente, HEAD, limiti e input estranei",async()=>{
  const path="/daily/scheda/pt-BR/abc/1/2";
  assert.equal((await get(path,"HEAD")).status,200);
  assert.equal((await get(path,"POST")).status,405);
  assert.equal((await get("/e/abc?l=pt")).status,200);
  for(const x of ["it/a/1/6","it/a/1/0","it/a/2/3","xx/a/1/2","it/%22/1/1","en/"+"x".repeat(81)+"/1/1"])
    assert.equal((await get("/daily/scheda/"+x)).status,404);
});

test("Il pulsante dell'invito raggiunge il Daily del giorno, mai la sfida generica", async()=>{
  for (const lingua of ["it","en","fr","es","pt-BR","de"]) {
    for (const giorno of [undefined,"2028-02-29"]) {
      const s=scheda({lingua,id:"aehtra-2",risolta:true,indizi:2,giorno});
      const u=new URL(s.url);
      u.searchParams.set("extra","privato");
      const pagina=await (await get(u.pathname+u.search)).text();
      assert.ok(!pagina.includes("privato"));
      const link=new URL(pagina.match(/<a href="([^"]+)"/)[1],u.origin);
      assert.equal(link.pathname,"/gioco/");
      assert.deepEqual(Object.fromEntries(link.searchParams),{
        daily:"aehtra-2",l:lingua.slice(0,2),...(giorno ? {giorno} : {})
      });
    }
  }
  for(const g of ["2026-02-29","2026-01-00","2026-13-19","", "2026-01-01&giorno=2026-01-02","%3Cscript%3E"]){
    assert.equal((await get("/daily/scheda/it/id/1/1?giorno="+g)).status,404);
  }
});
