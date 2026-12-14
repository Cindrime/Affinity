// Usa il lettore di letterali Dart già adoperato dai cataloghi di Allusive.
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const scansione = String.raw`
import json, re, sys
from pathlib import Path
sys.path.insert(0, 'tool/lingue')
from avvolgi import scansiona, sembra_testo
risultati = {}
for p in sorted(Path('lib').rglob('*.dart')):
    src = p.read_text(encoding='utf-8')
    righe = []
    for inizio, fine, _, raw, testo in scansiona(src):
        if not re.search(r'\bText\s*\(\s*$', src[max(0,inizio-100):inizio]):
            continue
        riga = src[src.rfind('\n',0,inizio)+1:src.find('\n',fine)]
        if '// no-tr' in riga or raw:
            continue
        # Non contare le sole interpolazioni, anche con trN e mappe annidate.
        piano = testo
        while re.search(r'\{[^{}]*\}', piano):
            piano = re.sub(r'\$?\{[^{}]*\}', '', piano)
        piano = re.sub(r'\$\w+', '', piano).strip()
        if sembra_testo(piano) or re.search(r'[A-Za-zÀ-ÿ]{2,}[:!?]', piano):
            righe.append(src.count('\n',0,inizio)+1)
    if righe:
        risultati[str(p)] = righe
print(json.dumps(risultati))
`;
const righe = JSON.parse(execFileSync('python3', ['-B', '-c', scansione], {
  cwd: fileURLToPath(new URL('../apps/gioco/', import.meta.url)), encoding: 'utf8',
}));
const elenco = Object.entries(righe);
const totale = elenco.reduce((n, [,r]) => n + r.length, 0);
console.log(`Trovati ${totale} candidati in ${elenco.length} file.`);
for (const [file, numeri] of elenco) {
  console.log(`\n- \`${file}\` (${numeri.length})`);
  for (let i = 0; i < numeri.length; i += 15)
    console.log('  - ' + numeri.slice(i, i + 15).join(', '));
}
