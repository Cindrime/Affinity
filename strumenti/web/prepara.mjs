// Completa la distribuzione Flutter con le stesse risorse della build iOS.
import {copyFile, mkdir, readFile, readdir, writeFile} from 'node:fs/promises';
import {join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {manifesto, parti} from '../archivio_affinita.mjs';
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
    } else {
      await copyFile(src, target);
    }
  }
}
await copia(join(repo, 'apps/gioco/assets'), dest);
