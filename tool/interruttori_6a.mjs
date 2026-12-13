import {readFileSync} from 'node:fs';
import {globSync,statSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
export function inventario(){
const righe=new Set();
for(const file of globSync('**/*.{dart,js,mjs,json,ts,py,jsonc}',{exclude:['**/node_modules/**','**/build/**','gioco/**','diz/**']})){
 if(!file||/^(gioco|test|node_modules)\//.test(file)||file.includes('/test/')||file.endsWith('.dart.js')) continue;
 if(statSync(file).size>5000000) continue;
 const sorgente=readFileSync(file,'utf8');
 if(sorgente.length>5000000 && !/funzione\(|regola<bool>|attivo|enabled/.test(sorgente))continue;
 const aggiungi=(k,v,i,dove)=>righe.add('|'+k+'|'+v+'|'+dove+'|['+file+':'+i+'](../'+file+'#L'+i+')|');
 for(const [j,l] of sorgente.split('\n').entries()){
   if(l.length>4000||l.trimStart().startsWith('//'))continue;
   for(const [,k,v] of l.matchAll(/AspettoRemoto\.funzione\(['"]([\w.-]+)['"](?:,\s*ripiego:\s*(true|false))?/g)) aggiungi('funzioni.'+k,v||'true',j+1,'Admin → Aspetto');
   for(const [,k,v] of l.matchAll(/regola<bool>\(['"]([\w.-]+)['"],\s*(true|false)/g)) aggiungi(k,v,j+1,'Admin → Aspetto');
   for(const [,k,v] of l.matchAll(/["']?([\w.-]*(?:attiv[oa]|abilitat[oa]|enabled|scritture|guadagni|spento))["']?\s*:\s*(true|false)\b/gi)) aggiungi(k,v+' nel codice',j+1,'Verificare pannello o configurazione');
   for(const [,k] of l.matchAll(/\benv\??\.([A-Z_0-9]*(?:ATTIV[OA]|SPENT[OAIE]|ENABLED|DISABLED|SANDBOX))\b/g)) aggiungi(k,'da verificare',j+1,'Ambiente Worker');
 }
}
return (['|Nome|Valore iniziale o osservato|Dove|Fonte|','|---|---|---|---|',...[...righe].sort()].join('\n'));
}
if(process.argv[1] && import.meta.url===pathToFileURL(process.argv[1]).href) console.log(inventario());
