// Anteprima locale isolata. Eseguire dalla radice con Node 24:
// node --import ./test/registra.mjs strumenti/web/anteprima.mjs
import {createServer} from 'node:http';
import {createReadStream} from 'node:fs';
import {stat} from 'node:fs/promises';
import {resolve, extname, sep} from 'node:path';
import {crea} from '../../test/ambiente.mjs';

const root = resolve('apps/gioco/build/anteprima');
const tipi = {
  '.html':'text/html; charset=utf-8', '.js':'application/javascript',
  '.json':'application/json', '.wasm':'application/wasm', '.png':'image/png',
  '.jpg':'image/jpeg', '.webp':'image/webp', '.svg':'image/svg+xml',
  '.ttf':'font/ttf', '.mp3':'audio/mpeg', '.ogg':'audio/ogg', '.mp4':'video/mp4',
};
const gioco = crea();
gioco.U.adesso = () => Date.now();
const azioni = new Set(['ospite','stanza-crea','stanza-entra','stanza-stato',
  'stanza-mossa','stanza-esci','stanza-avvia','duello-crea','duello-entra',
  'duello-classica-cerca','duello-stato','duello-mossa','duello-esci','duello-annulla']);
createServer(async (req,res) => {
  res.setHeader('Cache-Control','no-store');
  res.setHeader('Content-Security-Policy', "connect-src 'self' blob: data:; frame-src 'none'; form-action 'self'");
  try {
    const path = decodeURIComponent(new URL(req.url,'http://localhost').pathname);
    // Anche le lingue scaricabili restano locali, senza contattare la produzione.
    const dati = /^\/api\/motore\/(de|en|es|fr|pt)\/(vocabolario\.txt|vettori\.bin)$/.exec(path);
    if (dati && (req.method === 'GET' || req.method === 'HEAD')) {
      const file = resolve('data/motore', dati[1], dati[2]);
      res.setHeader('Content-Length', (await stat(file)).size);
      res.setHeader('Content-Type', dati[2].endsWith('.txt') ? 'text/plain; charset=utf-8' : 'application/octet-stream');
      if (req.method === 'HEAD') return res.end();
      return createReadStream(file).on('error',()=>res.destroy()).pipe(res);
    }
    if (path.startsWith('/api/')) {
      res.setHeader('Content-Type','application/json; charset=utf-8');
      if (!path.startsWith('/api/acc/') || !azioni.has(path.slice(9))) {
        res.writeHead(404).end(JSON.stringify({errore:'Anteprima privata. Usa Gioca subito per giocare come ospite.'}));
        return;
      }
      let raw = '';
      for await (const part of req) {
        raw += part;
        if (raw.length > 65536) return res.writeHead(413).end();
      }
      const {status,j} = await gioco.chiama(path,{
        metodo:req.method, corpo:raw ? JSON.parse(raw) : undefined,
        token:req.headers.authorization?.replace(/^Bearer /i,''),
        intestazioni:{'cf-connecting-ip':'127.0.0.1'},
      });
      return res.writeHead(status).end(JSON.stringify(j));
    }
    const file = resolve(root, '.' + (['/','/gioco/','/gioco'].includes(path) ? '/gioco/index.html' : path));
    if (!file.startsWith(root+sep) || !(await stat(file)).isFile()) return res.writeHead(404).end();
    res.setHeader('Content-Type',tipi[extname(file)] || 'application/octet-stream');
    createReadStream(file).on('error',()=>res.destroy()).pipe(res);
  } catch (e) {
    res.writeHead(e.code === 'ENOENT' ? 404 : 400).end();
  }
}).listen(3000,'0.0.0.0');
