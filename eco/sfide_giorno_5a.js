import originale from './sfide_giorno_5a.json' with {type:'json'};
import {leggiCatalogo} from './formati_lotti_56_5a.js';
import {muoviTxn} from './ledger.js';
import {moneteDiPartita} from './config.js';
import {scrittureAttive} from './utenti.js';
const dati = leggiCatalogo('sfide_giorno_5a',originale);

const roma = new Intl.DateTimeFormat('sv-SE',{timeZone:'Europe/Rome'});
const premio = moneteDiPartita(21,5,1);
export function scegli(ora, lingua) {
  if (!dati) return null;
  const giorno = roma.format(ora);
  const i = Date.parse(giorno+'T00:00Z') / 86400000;
  const n = (i % 60 + 60) % 60;
  const l = Math.max(0,dati.lingue.indexOf(lingua === 'pt' ? 'pt-BR' : lingua));
  const soluzione = dati.parole[n][l].toLowerCase();
  const lettere = [...soluzione];
  const resto = lettere.slice(1).sort();
  if (lettere[0]+resto.join('') === soluzione) resto.reverse();
  const anche = dati.anche?.[dati.lingue[l]]?.[soluzione] || [];
  return {soluzione, anche, sfida:{giorno,lingua:dati.lingue[l],istruzioni:dati.istruzioni[l],
    lettere:lettere[0]+resto.join(''),monete:premio}};
}

// 18/12/2026: senza accenti e maiuscole («etoile» = «étoile»); valgono anche le altre parole vere con le
// stesse lettere e la stessa prima lettera (es. «leak» per «lake», «cena» per «cane»), elencate in «anche».
const pulisci = (x) => x.trim().normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/ß/g,'ss');
export function rispostaGiusta(scelta, risposta) {
  if (typeof risposta !== 'string' || risposta.length > 64) return false;
  const r = pulisci(risposta);
  return [scelta.soluzione, ...scelta.anche].some(w => pulisci(w) === r);
}

export async function sfidaGiorno({st,uid,ora},metodo,b,lingua) {
  const scelta = scegli(ora,lingua);
  if (!scelta) return new Response(null,{status:503,headers:{'cache-control':'no-store'}});
  const {soluzione,sfida} = scelta;
  const chiave = 'sfida-giorno:'+uid+':'+sfida.giorno;
  const risposta = (dati,status=200) => Response.json(dati,{status,headers:{'cache-control':'no-store'}});
  return st.transaction(async tx => {
    if ((await tx.get('cfg:sfida-giorno:v1'))?.attivo === false) return risposta({},404);
    if (metodo === 'GET') return risposta({...sfida,ritirato:!!await tx.get('lk:'+chiave)});
    if (metodo !== 'POST') return risposta({},405);
    if (b.giorno !== sfida.giorno) return risposta({codice:'scaduta'},409);
    if (!rispostaGiusta(scelta,b.risposta)) return risposta({corretta:false});
    if (!await scrittureAttive(tx)) return risposta({codice:'scritture_disabilitate'},503);
    const mov = await muoviTxn(tx,uid,{chiave,tipo:'sfida-giorno',monete:premio,rif:sfida.giorno},ora);
    return risposta({corretta:true,duplicato:mov.duplicato,monete:mov.duplicato ? 0 : mov.voce.monete});
  });
}
