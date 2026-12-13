// Completa la distribuzione Flutter con le stesse risorse della build iOS.
import {copyFile, mkdir, readFile, readdir, writeFile} from 'node:fs/promises';
import {join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {manifesto, parti} from '../archivio_affinita.mjs';
import {archivioConMira, indiceParole} from '../archivio_mira.mjs';
import {gunzipSync} from 'node:zlib';
import {existsSync} from 'node:fs';
const repo = fileURLToPath(new URL('../../', import.meta.url));
const dest = resolve(process.argv[2] || join(repo, 'gioco'), 'assets/assets');
async function copia(dir, out) {
  await mkdir(out, {recursive:true});
  for (const voce of await readdir(dir, {withFileTypes:true})) {
    const src = join(dir, voce.name), target = join(out, voce.name);
    if (voce.isDirectory()) { await copia(src, target); continue; }
    if (voce.name === 'affinita.bin') {
      // in due parti (limite 25 MiB dei file statici) + il manifesto per /api/affinita/archivio,
      // da cui l'app scarica l'archivio senza aspettare una build (eco/archivio_affinita.js)
      const bytes = await readFile(src);
      const [a, b] = parti(bytes);
      await writeFile(target + '.0', a);
      await writeFile(target + '.1', b);
      const motivi = await readFile(join(dir, 'motivi_affinita.gz'));
      await writeFile(join(out, 'affinita-archivio.json'), JSON.stringify(manifesto(bytes, motivi)));
      // la variante con i punteggi di Mira (data/affinita/mira.json.gz), servita se l'interruttore
      // «Affinità di Mira» è acceso (strumenti/archivio_mira.mjs, eco/archivio_affinita.js)
      const fileMira = join(repo, 'data/affinita/mira.json.gz');
      if (existsSync(fileMira)) {
        const mira = JSON.parse(gunzipSync(await readFile(fileMira)));
        const indice = indiceParole(await readFile(join(dir, 'vocabolario.txt'), 'utf8'), JSON.parse(await readFile(join(repo, 'data/affinita/extra.json'), 'utf8')));
        const {archivio: conMira, parole} = archivioConMira(bytes, motivi, mira, indice);
        const [ma, mb] = parti(conMira);
        await writeFile(join(out, 'affinita-mira.bin.0'), ma);
        await writeFile(join(out, 'affinita-mira.bin.1'), mb);
        await writeFile(join(out, 'affinita-archivio-mira.json'), JSON.stringify({...manifesto(conMira, motivi), mira: mira.versione}));
        console.log('Archivio con Mira: ' + parole + ' parole cambiate, versione ' + manifesto(conMira, motivi).versione);
      }
    } else {
      await copyFile(src, target);
    }
  }
}
await copia(join(repo, 'apps/gioco/assets'), dest);
