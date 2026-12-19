// Ridivide i pezzi del server (data/affinita/mira-srv/<lingua>/p<n>.json.gz) col numero di pezzi attuale (PARTI_MIRA),
// senza rifare applica.mjs: stesso contenuto, stessa versione. Uso: node strumenti/affinita_mira/ridividi_srv.mjs
import { readFileSync, writeFileSync, readdirSync, rmSync } from 'node:fs';
import { gunzipSync, gzipSync } from 'node:zlib';
import { PARTI_MIRA, parteMira, LINGUE_MIRA } from '../../eco/affinita_mira.js';
const A = new URL('../../', import.meta.url).pathname;
for (const l of LINGUE_MIRA) {
  const d = A + 'data/affinita/mira-srv/' + l + '/', t = JSON.parse(readFileSync(d + 'testa.json', 'utf8'));
  const tutti = {}, vecchi = readdirSync(d).filter((f) => /^p\d+\.json\.gz$/.test(f));
  for (const f of vecchi) Object.assign(tutti, JSON.parse(gunzipSync(readFileSync(d + f))));
  for (const f of vecchi) rmSync(d + f);
  const parti = Array.from({ length: PARTI_MIRA }, () => ({}));
  for (const id of Object.keys(tutti)) parti[parteMira(id)][id] = tutti[id];
  parti.forEach((x, n) => writeFileSync(d + 'p' + n + '.json.gz', gzipSync(JSON.stringify(x), { level: 9 })));
  writeFileSync(d + 'testa.json', JSON.stringify({ ...t, parti: PARTI_MIRA }));
  console.log(l, Object.keys(tutti).length, 'enigmi in', PARTI_MIRA, 'pezzi (prima', vecchi.length + ')');
}
