import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
const leggi=p=>readFileSync(new URL('../'+p,import.meta.url),'utf8');
export function duplicati(gruppi){
  const visti=new Map(),esiti=[];
  for(const [tipo,ids] of Object.entries(gruppi))for(const id of ids){
    if(visti.has(id)&&visti.get(id)!==tipo)esiti.push([id,visti.get(id),tipo]);
    else visti.set(id,tipo);
  }
  return esiti;
}
export function gruppi(){
  const premi=leggi('apps/gioco/lib/servizi/premi.dart');
  const ids=(f,re)=>[...f.matchAll(re)].map(m=>m[1]);
  const missioni=['missioni','missioni_stagione'].flatMap(f=>ids(leggi('apps/gioco/lib/servizi/'+f+'.dart'),/Missione(?:Stagione)?\('([^']+)'/g));
  const titoli=ids(premi,/Cosmetico\('(t\d+)'/g);
  const eventi=JSON.parse(leggi('eco/eventi_5a.json')).eventi.map(x=>x.id);
  const b=JSON.parse(leggi('eco/badge_6a.json'));
  const badge=[...Object.keys(b.speciali),...Object.keys(b.temi).flatMap(t=>b.livelli.map(l=>'badge_'+t+'_'+l))];
  const n=Number(premi.match(/i < (\d+); i\+\+\) PremioStudio\('badge_/)[1]);
  const altri=premi.match(/const _nomi6B = (.*);/)[1].match(/\('/g).length;
  for(let i=1;i<=n+altri;i++)badge.push('badge_'+String(i).padStart(i<=n?2:3,'0'));
  return {missioni,titoli,eventi,badge};
}
if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href){
  const esiti=duplicati(gruppi());
  console.log(esiti);
  if(esiti.length)process.exitCode=1;
}
