import {readFileSync,existsSync} from "node:fs";
import {pathToFileURL} from "node:url";
import {FESTE} from "../eco/temi_feste.js";
import {TEMI} from "../eco/tema_settimana.js";
const lingue=["it","en","es","fr","de","pt-BR"];
const leggi=p=>readFileSync(p,"utf8");
const diz=Object.fromEntries(lingue.slice(1).map(l=>[l,JSON.parse(leggi("apps/gioco/assets/lingue/"+l.slice(0,2)+".json"))]));
const valido=s=>typeof s==="string" && s.trim().length>0;
export function mancanti({nome}) {
  return lingue.filter(l=>!valido(typeof nome==="string"?(l==="it"?nome:diz[l][nome]):nome?.[l]));
}
export function catalogo(file="eco/eventi_5a.json") {
  const titoli=[...leggi("apps/gioco/lib/servizi/premi.dart").matchAll(/Cosmetico\('(t\d+)', '((?:\\.|[^'\\])+)'/g)].map(([,id,nome])=>({id,nome:nome.replaceAll("\\'","'")}));
  if (!titoli.length) throw Error("Catalogo titoli non riconosciuto");
  const eventi=existsSync(file)?JSON.parse(leggi(file)).eventi:[];
  return [...titoli,...FESTE,...Object.entries(TEMI).map(([id,t])=>({id,...t})),...eventi];
}
if (process.argv[1] && import.meta.url===pathToFileURL(process.argv[1]).href) {
  const file=process.argv[2]||"eco/eventi_5a.json";
  if (!existsSync(file)) {console.warn("Calendario assente. Passa il file della PR 216.");process.exitCode=2;}
  const righe=catalogo(file);
  for(const voce of righe){
    const assenti=mancanti(voce);
    if(assenti.length){console.log(voce.id,assenti.join(", "));process.exitCode=1;}
  }
  console.log(righe.length,"nomi controllati");
}
