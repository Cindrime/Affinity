import test from 'node:test';
import assert from 'node:assert/strict';
import {crea} from './ambiente.mjs';
import {readFileSync} from 'node:fs';
const shop=readFileSync(new URL('../apps/gioco/lib/schermate/negozio.dart',import.meta.url),'utf8');
const premi=readFileSync(new URL('../apps/gioco/lib/servizi/premi.dart',import.meta.url),'utf8');
test('Cornici classiche e Studio verificano il possesso prima di spendere',()=>{
  assert.match(shop,/if \(pr\.posseduti\.contains\(c\.id\) \|\| c\.prezzo == 0\) \{[^}]*\} else if \(await pr\.spendi\(c\.prezzo\)/);
  assert.match(shop,/if \(premioPosseduto\(pr, x\)\) \{[^}]*\} else if \(prezzo(Studio|Premio)/);
  assert.match(premi,/bool premioPosseduto[^\n]*p\.posseduti\.contains\(x\.id\)/);
});
for(const [tipo,re] of [['titoli',/cosmetici\[['"]titoli['"]\]/],['badge',/\bpremiBadge\b|\bpremiBacheca\b/]]){
  test(tipo+' senza catalogo di acquisto nel negozio',()=>assert.doesNotMatch(shop,re));
}
