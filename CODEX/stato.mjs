// Uso: node CODEX/stato.mjs  → stampa la prossima voce non fatta e quante ne restano.
import {readFileSync,existsSync,readdirSync} from 'node:fs';
const coda=['CODA.md','CODA_2.md'].filter(f=>existsSync(new URL('./'+f,import.meta.url))).map(f=>readFileSync(new URL('./'+f,import.meta.url),'utf8')).join('\n');
const voci=[...coda.matchAll(/^### (\d{3}) · (.+)$/gm)].map(m=>({id:m[1],titolo:m[2]}));
const fatte=new Set(existsSync(new URL('./fatte/',import.meta.url))?readdirSync(new URL('./fatte/',import.meta.url)).map(f=>f.slice(0,3)):[]);
const resto=voci.filter(v=>!fatte.has(v.id));
console.log(`Voci: ${voci.length} · fatte: ${voci.length-resto.length} · restano: ${resto.length}`);
if(resto.length) console.log(`PROSSIMA: ${resto[0].id} · ${resto[0].titolo}\nDopo: ${resto.slice(1,4).map(v=>v.id).join(', ')}`);
else console.log('Coda finita: leggi CODEX/IDEE.md e prendi le idee approvate.');
