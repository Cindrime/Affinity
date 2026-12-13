// "versione" identifica il contenuto. Nei manifesti precedenti a "version"
// la versione dello schema è indicata soltanto da "formato".
const positivo = n => Number.isSafeInteger(n) && n > 0;
const blocco = b => positivo(b?.byte) && typeof b.crc === 'string' && /^[0-9a-f]{8}$/.test(b.crc);

export function controllaManifesto(m, avvisa = console.warn) {
  if (m?.formato === 1 && (!Object.hasOwn(m, 'version') || m.version === 1) &&
      typeof m.versione === 'string' && /^[0-9a-f]{8}-\d+$/.test(m.versione) &&
      typeof m.firma === 'string' && m.firma.trim() && positivo(m.soluzioni) &&
      blocco(m) && blocco(m.motivi) && Array.isArray(m.parti) && m.parti.length === 2 &&
      blocco(m.parti[0]) && blocco(m.parti[1]) && m.parti[0].byte + m.parti[1].byte === m.byte &&
      (m.pesi == null || (Array.isArray(m.pesi) && m.pesi.length === 4 && m.pesi.every(Number.isFinite)))) {
    if (!Object.hasOwn(m, 'version')) {
      avvisa('affinita-archivio.json senza version, uso formato 1');
      return {...m, version: 1};
    }
    return m;
  }
  avvisa('affinita-archivio.json incompatibile');
  throw Error('Manifesto archivio non valido');
}
