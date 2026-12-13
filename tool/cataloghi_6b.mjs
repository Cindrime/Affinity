import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';

const leggi = file => readFileSync(new URL('../apps/gioco/' + file, import.meta.url), 'utf8');
const lingue = ['en','es','fr','de','pt'];
export function verifica(src = leggi('lib/servizi/premi.dart')) {
  src = src.replaceAll("\\'", "’");
  const errori = [], ids = new Set(), nomi = new Set();
  function registra(id, nome) {
    if (!id || ids.has(id)) errori.push('ID ' + id);
    if (!nome.trim()) errori.push('Nome ' + id);
    ids.add(id);
    nomi.add(nome.replaceAll("’", "'"));
  }
  const base = [...src.match(/const _nomi = \[(.*?)\];/)[1].matchAll(/'([^']*)'/g)].map(m => m[1]);
  for (const [tipo, sigla] of [['badge','B'],['medaglia','M'],['cornice_studio','C']]) {
    const lista = src.split('const _nomi6'+sigla+' = ')[1].split('];')[0];
    const extra = [...lista.matchAll(/\('([^']*)', '/g)].map(m => m[1]);
    if (base.length !== 30 || !extra.length || !src.includes("_studio6('"+tipo+"'")) errori.push(tipo);
    [...base,...extra].forEach((nome,i) => registra(tipo+'_'+String(i+1).padStart(i<30?2:3,'0'),nome));
  }
  for (const [,id,nome] of src.matchAll(/PremioStudio\('(cornice_[^'$]+)', 'cornici', '([^']*)'/g)) registra(id,nome);
  const titoli = src.split("'titoli': [")[1].split('],')[0];
  for (const [,id,nome] of titoli.matchAll(/Cosmetico\('([^']*)', '([^']*)'/g)) registra(id,nome);
  const prezzi = [...src.match(/prezzoStudio.*?\{(.+)\}/)[1].matchAll(/=> (-?\d+)/g)];
  if (!prezzi.length || prezzi.some(m=>Number(m[1])<0)) errori.push('Prezzi');
  for (const l of lingue) {
    const diz = JSON.parse(leggi('assets/lingue/'+l+'.json'));
    for (const nome of nomi) if (!diz[nome]?.trim()) errori.push(l+' '+nome);
  }
  return {totale:ids.size, nomi:nomi.size, errori};
}
if (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url) {
  const esito = verifica();
  console.log(esito);
  if (esito.errori.length) process.exitCode = 1;
}
