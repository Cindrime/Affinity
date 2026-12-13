// Archivio delle percentuali CON i punteggi di Mira (13/12/2026).
// strumenti/web/prepara.mjs lo prepara a ogni deploy del Worker partendo dall'archivio della build
// (apps/gioco/assets/dati/affinita.bin) e da data/affinita/mira.json.gz: in ogni riga di soluzione le
// parole giudicate da Mira prendono il suo punteggio, tutte le altre restano come nel modello di base.
// Il Worker serve questo archivio o quello della build a seconda dell'interruttore «Affinità di Mira»
// (eco/archivio_affinita.js): spegnendolo i telefoni tornano da soli all'archivio della build.
import { gzipSync, gunzipSync } from 'node:zlib';
import { crc32, intestazione } from './archivio_affinita.mjs';

/** Indice parola → posizione nella riga (vocabolario + parole extra, come eco/affinita.js indicizza). */
export function indiceParole(vocabolario, extra) {
  return new Map([...vocabolario.split('\n'), ...extra].map((p, i) => [p, i]));
}

/** Mette i punteggi di Mira dentro una riga di percentuali (Uint16, centesimi di punto). Torna quante parole ha cambiato. */
export function applicaRiga(riga, voci, indice) {
  let n = 0;
  for (const [w, v] of Object.entries(voci || {})) {
    const i = indice.get(w);
    if (i !== undefined && i < riga.length) { riga[i] = v; n++; }
  }
  return n;
}

/** Archivio nuovo (stesso formato di affinita.bin) con i punteggi di Mira; contenuto/versione nuovi. */
export function archivioConMira(archivio, motivi, mira, indice) {
  const n = archivio[0] | (archivio[1] << 8) | (archivio[2] << 16) | (archivio[3] << 24);
  const h = intestazione(archivio);
  if (mira.firma !== h.vocabolario) throw new Error('Punteggi di Mira fatti con un altro vocabolario: rifalli');
  const dati = archivio.subarray(4 + n);
  const righe = {}, blocchi = [];
  let offset = 0, parole = 0;
  for (const [parola, [inizio, lungo]] of Object.entries(h.righe)) {
    let z = dati.subarray(inizio, inizio + lungo);
    if (mira.soluzioni[parola]) {
      const g = gunzipSync(z);
      const riga = new Uint16Array(g.buffer, g.byteOffset, g.length / 2).slice();
      parole += applicaRiga(riga, mira.soluzioni[parola], indice);
      z = gzipSync(new Uint8Array(riga.buffer), { level: 6 });
    }
    righe[parola] = [offset, z.length]; offset += z.length; blocchi.push(z);
  }
  const { contenuto: _, ...resto } = h;
  const base = { ...resto, righe, mira: mira.versione };
  const contenuto = crc32(...blocchi, motivi, Buffer.from(JSON.stringify(base))) + '-' + offset;
  const testa = Buffer.from(JSON.stringify({ ...base, contenuto }));
  const misura = Buffer.alloc(4); misura.writeUInt32LE(testa.length);
  return { archivio: new Uint8Array(Buffer.concat([misura, testa, ...blocchi])), parole };
}
