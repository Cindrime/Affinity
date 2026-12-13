// Archivio delle percentuali (affinita.bin) scaricabile dal server (13/12/2026).
// L'app lo prende da /api/affinita/archivio quando la versione è diversa da quella inclusa nella build:
// così un ritocco alle affinità (o i nuovi pesi) arriva ai telefoni con un deploy del Worker, senza build iOS.
//
// Controllo di integrità: CRC-32 (lo stesso dello zip/gzip) e misura di ogni parte, poi l'app rilegge
// l'intestazione e controlla che firma del vocabolario e versione coincidano.

const TABELLA = (() => {
  const t = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    t[n] = c >>> 0;
  }
  return t;
})();

/** CRC-32 di uno o più pezzi (come se fossero attaccati), in esadecimale di 8 cifre. */
export function crc32(...pezzi) {
  let c = 0xffffffff;
  for (const p of pezzi) for (let i = 0; i < p.length; i++) c = TABELLA[(c ^ p[i]) & 255] ^ (c >>> 8);
  return ((c ^ 0xffffffff) >>> 0).toString(16).padStart(8, '0');
}

/** L'intestazione JSON in testa all'archivio. */
export function intestazione(archivio) {
  const n = archivio[0] | (archivio[1] << 8) | (archivio[2] << 16) | (archivio[3] << 24);
  return JSON.parse(new TextDecoder().decode(archivio.subarray(4, 4 + n)));
}

/** In quante parti si divide l'archivio (Cloudflare serve file statici fino a 25 MiB). */
export function parti(archivio) {
  const meta = Math.ceil(archivio.length / 2);
  return [archivio.subarray(0, meta), archivio.subarray(meta)];
}

/**
 * Il manifesto che il Worker restituisce a /api/affinita/archivio: versione (= intestazione.contenuto),
 * firma del vocabolario, misura e CRC dell'archivio intero, di ogni parte e dei motivi.
 */
export function manifesto(archivio, motivi) {
  const h = intestazione(archivio);
  if (!h.contenuto) throw new Error('affinita.bin senza «contenuto»: rigeneralo con strumenti/prepara_percentuali.mjs');
  return {
    version: 1,
    formato: 1,
    versione: h.contenuto,
    firma: h.vocabolario,
    pesi: h.pesi ?? null,
    soluzioni: Object.keys(h.righe).length,
    byte: archivio.length,
    crc: crc32(archivio),
    parti: parti(archivio).map((p) => ({ byte: p.length, crc: crc32(p) })),
    motivi: { byte: motivi.length, crc: crc32(motivi) },
  };
}
