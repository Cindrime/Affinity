// Dalla radice del progetto, con Inkscape 1.x installato: node tool/anteprima.mjs
import {execFileSync} from 'node:child_process';

// Il viewBox del segno è 96 × 92. Si estende l’area attorno al suo centro
// a 240 × 126, poi si esporta a scala 5 su kInchiostro (tema.dart).
execFileSync('inkscape', [
  'apps/gioco/assets/grafica/marchio/segno.svg',
  '--export-area=-72:-17:168:109', '--export-width=1200',
  '--export-background=#09091A', '--export-background-opacity=1',
  '--export-filename=anteprima-allusive.png',
], {stdio: 'inherit'});
