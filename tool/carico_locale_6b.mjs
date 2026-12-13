import {crea} from '../test/ambiente.mjs';
import {performance} from 'node:perf_hooks';

globalThis.fetch = async () => { throw Error('Rete disabilitata'); };
const a = crea();
await a.enigmi(4);
console.log('|Rotta|Errori|Mediana ms|p95 ms|');
console.log('|---|---:|---:|---:|');
for (const nome of ['versione','enigmi','categorie','casi','casi-lingue','evento','diario','daily','daily/archivio','difficolta']) {
  const tempi = [];
  let errori = 0;
  for (let i=0; i<200; i++) {
    const inizio = performance.now();
    try {
      const {status} = await a.chiama('/api/'+nome);
      if (status < 200 || status >= 300) errori++;
    } catch { errori++; }
    tempi.push(performance.now() - inizio);
  }
  tempi.sort((a,b)=>a-b);
  console.log('|/api/'+nome+'|'+errori+'|'+((tempi[99]+tempi[100])/2).toFixed(3)+'|'+tempi[189].toFixed(3)+'|');
  if (errori) process.exitCode = 1;
}
