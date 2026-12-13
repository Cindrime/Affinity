// Valida i dati inclusi nel server prima di costruire indici o leggere gli interruttori.
const mappa = v => v !== null && typeof v === 'object' && !Array.isArray(v);
const testo = v => typeof v === 'string' && v.trim().length > 0;
const tutti = (v, valido) => mappa(v) && Object.values(v).every(valido);
const soglie = (r, n) => Array.isArray(r) && r.length === n + 1 && testo(r[0]) &&
  r.slice(1).every(v => Number.isSafeInteger(v) && v > 0);

const regole = {
  badge_6a: {
    valida: d => typeof d.attivo === 'boolean' && Array.isArray(d.livelli) &&
      d.livelli.length > 0 && d.livelli.every(testo) &&
      tutti(d.temi, r => soglie(r, d.livelli.length)) && tutti(d.speciali, r => soglie(r, 1)),
    ripiego: () => ({version:1, attivo:false, livelli:[], temi:{}, speciali:{}})
  },
  eventi_5a: {
    valida: d => d.versione === d.version && typeof d.attivo === 'boolean' &&
      Array.isArray(d.eventi) && d.eventi.every(e => mappa(e) && testo(e.id) &&
        typeof e.attivo === 'boolean' && testo(e.nome?.it) && testo(e.dal) && testo(e.al) &&
        testo(e.tema) && testo(e.modalita) && Number.isSafeInteger(e.premio) && e.premio > 0),
    ripiego: () => ({versione:1, attivo:false, eventi:[]})
  },
  nuovi: {
    valida: d => tutti(d.campi, r => Array.isArray(r) && r.length === 4 && testo(r[0]) &&
      r.slice(1).every(Number.isSafeInteger) && r[2] <= r[1] && r[1] <= r[3]),
    ripiego: () => ({version:1, campi:{}})
  },
  sfida_diretta: {
    valida: d => typeof d.attivo === 'boolean',
    ripiego: () => ({version:1, attivo:false})
  },
  temi_feste_lingue: {
    valida: d => tutti(d.lingue, nomi => tutti(nomi, testo)),
    ripiego: () => ({version:1, lingue:{}})
  }
};

export function leggiRegola(nome, dati, avvisa = console.warn) {
  const regola = regole[nome];
  if (mappa(dati) && dati.version === 1 && regola.valida(dati)) {
    // Il calendario salvato usa solo la chiave storica «versione».
    if (nome === 'eventi_5a') {
      const {version, ...calendario} = dati;
      return calendario;
    }
    return dati;
  }
  avvisa(nome + '.json incompatibile, uso i valori di riserva');
  return regola.ripiego();
}
