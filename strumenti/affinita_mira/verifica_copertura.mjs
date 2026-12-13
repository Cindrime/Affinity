// Controllo «tutte le parole all'appello» (richiesta di Andrei, 13/12/2026): per ogni enigma del catalogo e ogni
// parola che il giocatore può scrivere, in tutte e 6 le lingue, il gioco deve avere un punteggio.
// Uso: node strumenti/affinita_mira/verifica_copertura.mjs [cartella dei file mira-<l>.json.gz]
// Conta, per lingua: attese (enigmi × (vocabolario + parole nuove)), presenti, mancanti (deve essere 0).
// Stessa regola di app e tornei: parola giudicata da Mira → suo punteggio; parola del vocabolario → motore di base
// (italiano: riga dell'archivio affinita.bin; altre lingue: vettori, serve il vettore della soluzione e della parola);
// parola nuova non giudicata → come il suo equivalente.
import { readFileSync } from 'node:fs';
import { gunzipSync } from 'node:zlib';
import { intestazione } from '../archivio_affinita.mjs';
import { modello } from '../../eco/motore_lingue.js';
const A = new URL('../../', import.meta.url).pathname;
const cart = process.argv[2] || A + 'data/affinita/';
const LINGUE = ['it', 'en', 'es', 'pt', 'fr', 'de'];
const dati = A + 'apps/gioco/assets/dati/';
const cat = JSON.parse(readFileSync(dati + 'enigmi.json'));
const rev = JSON.parse(readFileSync(A + 'eco/revisione_catalogo.json'));
const lingue = JSON.parse(readFileSync(dati + 'enigmi_lingue.json'));
const enigmi = new Map();
for (const e of [...cat.enigmi, ...cat.classicaExtra, ...rev.filter((r) => r.indizi && r.id)]) enigmi.set(e.id, e);
const righe = intestazione(readFileSync(dati + 'affinita.bin')).righe;
const pulisci = (x) => String(x || '').toLowerCase().normalize('NFC').replace(/[’`]/g, "'").replace(/\s+/g, ' ').trim();
let totaleMancanti = 0;
const rapporto = {};
for (const l of LINGUE) {
  const f = JSON.parse(gunzipSync(readFileSync(cart + 'mira-' + l + '.json.gz')));
  const nuove = f.nuove || {};
  let voc, m = null;
  if (l === 'it') voc = [...readFileSync(dati + 'vocabolario.txt', 'utf8').split('\n'), ...JSON.parse(readFileSync(A + 'data/affinita/extra.json'))];
  else { const t = readFileSync(A + 'data/motore/' + l + '/vocabolario.txt', 'utf8'); voc = t.split('\n'); m = modello(t, new Int8Array(readFileSync(A + 'data/motore/' + l + '/vettori.bin'))); }
  voc = [...new Set(voc.filter(Boolean))];
  const conVettore = m ? voc.filter((w) => m.norme[m.indice.get(w)] > 0).length : voc.length;
  const r = { enigmi: 0, enigmiNonInLingua: 0, attese: 0, presenti: 0, mancanti: 0, parole: voc.length, paroleNuove: Object.keys(nuove).length,
    senzaVettore: voc.length - conVettore, nuoveSenzaEquivalente: 0, esempi: [] };
  const vset = new Set(voc);
  for (const w of Object.keys(nuove)) if (!vset.has(nuove[w])) r.nuoveSenzaEquivalente++;
  for (const [id, e] of enigmi) {
    const sol = l === 'it' ? e.parola : (lingue[id]?.lingue?.[l]?.parola || lingue[id]?.lingue?.[l]?.accettate?.[0]);
    if (!sol) { r.enigmiNonInLingua++; continue; }
    r.enigmi++;
    const giudicate = f.soluzioni[id] || {};
    // il motore di base dà un numero a tutte le parole se la soluzione ha la sua riga (it) o il suo vettore (altre)
    const baseOk = l === 'it' ? pulisci(sol) in righe : (() => { const p = pulisci(sol); const parti = m.indice.has(p) ? [p] : p.split(/[\s-]+/).filter((x) => x.length >= 2); return parti.some((x) => m.norme[m.indice.get(x)] > 0); })();
    const attese = voc.length + r.paroleNuove;
    let presenti;
    if (baseOk) presenti = conVettore + Object.keys(giudicate).filter((w) => vset.has(w) && m && !(m.norme[m.indice.get(w)] > 0)).length;
    else presenti = Object.keys(giudicate).filter((w) => vset.has(w)).length;
    // parole nuove: giudicate, oppure il loro equivalente ha un numero
    for (const [w, eq] of Object.entries(nuove)) {
      const okEq = vset.has(eq) && (giudicate[eq] !== undefined || (baseOk && (!m || m.norme[m.indice.get(eq)] > 0)));
      if (giudicate[w] !== undefined || okEq) presenti++;
      else if (r.esempi.length < 5) r.esempi.push(id + ':' + w);
    }
    if (!baseOk && r.esempi.length < 5) r.esempi.push(id + ':(soluzione «' + sol + '» senza ' + (l === 'it' ? 'riga nell\'archivio' : 'vettore') + ')');
    r.attese += attese; r.presenti += presenti;
  }
  r.mancanti = r.attese - r.presenti; totaleMancanti += r.mancanti;
  rapporto[l] = r;
  console.log(`${l}: enigmi ${r.enigmi} (non in questa lingua ${r.enigmiNonInLingua}); parole ${r.parole} + nuove ${r.paroleNuove}; ` +
    `attese ${r.attese}, presenti ${r.presenti}, MANCANTI ${r.mancanti}` + (r.senzaVettore ? `; parole del vocabolario senza vettore ${r.senzaVettore}` : '') +
    (r.esempi.length ? `; esempi: ${r.esempi.join(', ')}` : ''));
}
console.log(totaleMancanti === 0 ? 'TUTTE LE PAROLE ALL\'APPELLO: mancanti 0 in tutte le lingue.' : `MANCANO ${totaleMancanti} punteggi.`);
process.exitCode = totaleMancanti === 0 ? 0 : 1;
