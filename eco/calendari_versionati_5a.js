import parole from './parola_settimana.json' with {type:'json'};
import modalita from './modalita_settimana.json' with {type:'json'};
import enigma from './enigma_consigliato.json' with {type:'json'};

const lingue = ['it','en','es','fr','de','pt-BR'];
const testo = x => typeof x==='string' && x.trim().length>0;

function settimanale(d,conId) {
  if (typeof d.inizio!=='string' || !/^\d{4}-\d\d-\d\d$/.test(d.inizio)) return false;
  const data=new Date(d.inizio);
  if (data.getUTCDay()!==1 || !data.toISOString().startsWith(d.inizio)) return false;
  return Array.isArray(d.settimane) && d.settimane.length>0 &&
    d.settimane.every(riga=>(!conId || testo(riga?.id)) && lingue.every(l=>testo(riga?.[l])));
}

const regole = {
  parola_settimana: d=>settimanale(d,false),
  modalita_settimana: d=>settimanale(d,true),
  enigma_consigliato: d=>Number.isSafeInteger(d.giorniSenzaRipetizioni) && d.giorniSenzaRipetizioni>=0
};

export function leggiCalendario(nome,d,avvisa=console.warn) {
  if (!Object.hasOwn(regole,nome)) throw Error('Calendario sconosciuto');
  if (d?.version===1 && typeof d.attivo==='boolean' && regole[nome](d)) return d;
  avvisa(nome+'.json incompatibile');
  return null;
}

// Le rotte e il pannello usano la stessa copia verificata.
export const base_parola_settimana=leggiCalendario('parola_settimana',parole);
export const base_modalita_settimana=leggiCalendario('modalita_settimana',modalita);
export const base_enigma_consigliato=leggiCalendario('enigma_consigliato',enigma);

export function calendarioIndisponibile(admin,metodo) {
  const headers={'cache-control':'no-store'};
  if (admin) return new Response(null,{status:503,headers});
  if (metodo!=='GET') return new Response(null,{status:405,headers});
  return Response.json({version:1,attivo:false},{headers});
}
