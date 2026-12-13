import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';

const campi = s => [...new Set(s.match(/\{[\p{L}\d_]+\}/gu))].sort().join(',');
export function controlla(dizionari) {
  const chiavi = [...new Set(Object.values(dizionari).flatMap(Object.keys))].filter(campi);
  const errori = [];
  for (const k of chiavi) {
    for (const [l,d] of Object.entries(dizionari)) {
      if (campi(k) !== campi(d[k] ?? '')) errori.push({lingua:l,chiave:k});
    }
  }
  return {totale:chiavi.length,errori};
}
export function cataloghi() {
  return Object.fromEntries(['en','es','fr','de','pt'].map(l=>[l,JSON.parse(
    readFileSync(new URL('../apps/gioco/assets/lingue/'+l+'.json',import.meta.url),'utf8')
  )]));
}
if (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url) {
  const r = controlla(cataloghi());
  console.log(r);
  if (r.errori.length) process.exitCode = 1;
}
