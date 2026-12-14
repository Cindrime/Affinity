// Elenco chiuso dei cataloghi importati dal server. Per i formati storici
// senza versione numerica usiamo la revisione del contenuto, calcolata una volta.
import enigmi from '../apps/gioco/assets/dati/enigmi.json' with {type:'json'};
import traduzioni from '../apps/gioco/assets/dati/enigmi_lingue.json' with {type:'json'};
import relazioni from '../apps/gioco/assets/dati/relazioni.json' with {type:'json'};
import revisione from './revisione_catalogo.json' with {type:'json'};
import lessico from './lessico_rivali.json' with {type:'json'};
import corvo from './saghe/eredita-del-corvo.json' with {type:'json'};
import misteri from './saghe/misteri-dicembre.json' with {type:'json'};

const cataloghi = {enigmi,traduzioni,relazioni,revisione,lessico,corvo,misteri};
let versioni;
export async function versioniDati() {
  if (versioni) return versioni;
  const risultato = {};
  for (const [nome,dati] of Object.entries(cataloghi)) {
    // Nel catalogo e nelle saghe version indica il formato, non la revisione dei contenuti.
    if (nome!=='enigmi' && nome!=='corvo' && nome!=='misteri' && Number.isSafeInteger(dati.version) && dati.version > 0) risultato[nome] = dati.version;
    else {
      const bytes = new TextEncoder().encode(JSON.stringify(dati));
      const hash = await crypto.subtle.digest('SHA-256',bytes);
      risultato[nome] = Array.from(new Uint8Array(hash,0,8),n=>n.toString(16).padStart(2,'0')).join('');
    }
  }
  versioni = Object.freeze(risultato);
  return versioni;
}

export async function ultimoBackup(archivio) {
  if (!archivio) return null;
  const r = await archivio.get(archivio.idFromName('archivio')).fetch(new Request('https://x/elenco'));
  if (!r.ok) return null;
  const {backup} = await r.json();
  if (!Array.isArray(backup)) return null;
  let ultimo = null;
  for (const voce of backup) {
    const data = voce?.quando;
    if (voce?.errori?.length || typeof data !== 'string' || !/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$/.test(data)) continue;
    if (Number.isFinite(Date.parse(data)) && new Date(data).toISOString() === data && (!ultimo || data > ultimo)) ultimo = data;
  }
  return ultimo;
}
