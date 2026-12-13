// Snapshot offline delle righe prodotte dallo stesso motore usato dal Worker.
import { readFileSync, writeFileSync } from 'node:fs';
import { gzipSync, gunzipSync } from 'node:zlib';
import { indicizza, rigaPercentuali, pesi4 } from '../eco/affinita.js';
import { crc32 } from './archivio_affinita.mjs';
// Con AFFINITY_PESI_4="54.2,38.5,1,6.3" l'archivio del telefono usa il modello a 4 pesi (come il Worker
// con la stessa variabile). Senza, resta il modello di prima.
const quattro = pesi4(process.env);
if (process.env.AFFINITY_PESI_4 && !quattro) throw new Error('AFFINITY_PESI_4 non valido');
const dati = new URL('../apps/gioco/assets/dati/',import.meta.url);
const profili = new URL('../data/affinita/',import.meta.url);
const leggi = (nome,base=dati)=>JSON.parse(readFileSync(new URL(nome,base),'utf8'));
const voc=readFileSync(new URL('vocabolario.txt',dati),'utf8');
const extra=leggi('extra.json',profili);
const modello=indicizza(voc,extra,new Int8Array(readFileSync(new URL('vettori.bin',dati))),
  new Int8Array(readFileSync(new URL('vettori-extra.bin',profili))));
const cat=leggi('enigmi.json');
const revisioni=leggi('../eco/revisione_catalogo.json',new URL('./',import.meta.url));
const parole=new Set([...cat.enigmi,...cat.classicaExtra,...revisioni.filter(r=>r.indizi)].map(e=>e.parola));
const indice={}, blocchi=[];
const motivi = {};
// Conserva solo un segnale documentato e forte. Un punto vale la sua quota nel calcolo reale.
function motiviRecord(evidenze) {
  const risultato = [];
  for (let i = 0; i < evidenze.length; i += 2) {
    const valori = evidenze[i + 1];
    let scelto = -1, peso = 0;
    for (const [tipo, quota] of [30, 30, 25, 10].entries()) {
      const forza = (valori >>> (8 * tipo)) & 255;
      if (forza >= 65 && forza * quota > peso) {
        scelto = tipo;
        peso = forza * quota;
      }
    }
    if (scelto >= 0) risultato.push(evidenze[i] * 4 + scelto);
  }
  return risultato;
}
let offset=0;
for(let i=0;i<64;i++){
  const profilo=JSON.parse(gunzipSync(readFileSync(new URL(i+'.gz',profili))));
  for(const parola of parole){
    if(modello.indice.get(parola)%64!==i) continue;
    motivi[parola] = motiviRecord(profilo[parola] || []);
    const riga=rigaPercentuali(modello,parola,profilo[parola]||[],{quattro});
    const z=gzipSync(new Uint8Array(riga.buffer),{level:6});
    indice[parola]=[offset,z.length]; offset+=z.length; blocchi.push(z);
  }
}
const {relazioni, pisteSolo, vicinanzeSolo} = leggi('legami_editoriali.json', new URL('../eco/', import.meta.url));
for (const [soluzione, piste] of Object.entries(pisteSolo)) {
  for (const [tentativo, tipo] of Object.entries(piste)) {
    if (!vicinanzeSolo[soluzione]?.[tentativo]?.[4]) throw new Error('Pista senza nota editoriale: ' + tentativo);
    relazioni[soluzione][tentativo] = tipo;
  }
}
const motiviGz = gzipSync(JSON.stringify({
  firma: leggi('versione.json', profili).firma, motivi, relazioni
}));
writeFileSync(new URL('motivi_affinita.gz', dati), motiviGz);

// «contenuto» è la versione dell'archivio: cambia appena cambia una riga, i motivi o i pesi.
// L'app la confronta con quella del server (/api/affinita/archivio) e scarica l'archivio solo se è diversa.
const firma = leggi('versione.json',profili).firma;
const base = {versione:1,pesi:quattro||null,extra,ids:[...cat.enigmi,...cat.classicaExtra].map(e=>e.id),vocabolario:firma,righe:indice};
const contenuto = crc32(...blocchi, motiviGz, Buffer.from(JSON.stringify(base))) + '-' + offset;
const header=Buffer.from(JSON.stringify({...base,contenuto}));
const size=Buffer.alloc(4);size.writeUInt32LE(header.length);
writeFileSync(new URL('affinita.bin',dati), Buffer.concat([size,header,...blocchi]));
console.log(Object.keys(indice).length+' soluzioni, '+offset+' byte compressi, versione '+contenuto+'.');
