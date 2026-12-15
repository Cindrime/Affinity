// node tool/peso_immagini.mjs > immagini.json
import { readdirSync, statSync } from 'node:fs';
import { join, relative, sep } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

export function inventario(radice = fileURLToPath(new URL('../apps/gioco/assets/', import.meta.url))) {
  const grandi = [], daValutare = [];
  function visita(cartella) {
    for (const voce of readdirSync(cartella, {withFileTypes:true})) {
      const file = join(cartella, voce.name);
      if (voce.isDirectory()) { visita(file); continue; }
      if (!voce.isFile() || !/\.(webp|jpe?g|png|gif|avif|svg|bmp)$/i.test(file)) continue;
      const nome = relative(radice, file).split(sep).join('/');
      const byte = statSync(file).size;
      const record = {nome, byte};
      if (byte > 300000) grandi.push(record);
      // Le risorse native e il marchio restano nel formato originale.
      if (/\.(png|bmp)$/i.test(nome) && !/^grafica\/(marchio\/|icona\.png$|sigillo_affinity\.png$)/i.test(nome)) {
        daValutare.push({...record, formato: 'WebP senza perdita, verificare trasparenza e riferimenti'});
      }
    }
  }
  visita(radice);
  const ordine = (a,b) => b.byte - a.byte || a.nome.localeCompare(b.nome, 'it');
  return {sogliaByte:300000, grandi:grandi.sort(ordine), daValutare:daValutare.sort(ordine)};
}
if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href)
  console.log(JSON.stringify(inventario(), null, 2));
