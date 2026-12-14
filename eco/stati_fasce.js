import fileFasce from './stati_fasce.json' with {type:'json'};

import {leggiTestiFasce} from './testi_fasce_5a.js';
const dati=leggiTestiFasce(fileFasce);

export function statoFascia(inizio,ora,lingua,partecipato=false) {
  if (!dati) return;
  const codice = String(lingua).toLowerCase().split('-')[0];
  const l = codice==='pt' ? 'pt-BR' : codice;
  const [aperta,chiusa,attesa] = Object.hasOwn(dati.testi,l) ? dati.testi[l] : dati.testi.it;
  const minuti = Math.ceil((Date.parse(inizio)-ora)/60000);
  if (partecipato || !(minuti>0)) return chiusa;
  return aperta+' · '+attesa.replace('{n}',String(minuti));
}

export async function messaggiFasce(st,qualifica,ora,lingua) {
  if (!dati) return;
  const cfg = await st.get('cfg:fasce:v1');
  if (cfg?.versione !== dati.version || cfg.messaggi !== true) return;
  const scelta = qualifica.scelta && await st.get('tr:'+qualifica.scelta);
  const chiusa = !!scelta && scelta.stato !== 'iscrizioni';
  for (const f of qualifica.fasce) f.statoTesto = statoFascia(f.inizio,ora,lingua,chiusa);
  if (!qualifica.fasce.length) qualifica.statoTesto = statoFascia(null,ora,lingua,true);
}
