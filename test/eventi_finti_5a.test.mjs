import test from "node:test";
import assert from "node:assert/strict";
import finti from "./dati/eventi_finti_5a.json" with {type:"json"};
import {FESTE} from "../eco/temi_feste.js";
import {TETTO_MONETE_PARTITE_GIORNO} from "../eco/config.js";

test("tre esempi con sei nomi, date e temi esistenti",()=>{
  assert.equal(finti.versione,1);
  assert.equal(finti.attivo,false);
  assert.equal(new Set(finti.eventi.map(e=>e.id)).size,3);
  for(const e of finti.eventi){
    assert.ok(e.id.startsWith("prova-") && e.dal<=e.al && FESTE.some(t=>t.id===e.tema));
    assert.ok(e.premio>0 && e.premio<=TETTO_MONETE_PARTITE_GIORNO);
    for(const l of ["it","en","es","fr","de","pt-BR"]) assert.ok(e.nome[l].trim());
  }
});
